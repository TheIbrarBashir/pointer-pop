import AppKit
import QuartzCore

/// Shows a big cursor on top of the real one and animates it:
/// pops up with a spring, stays while you keep shaking, then eases back down.
///
/// One small transparent, click-through window follows the pointer, so the
/// effect works on any display and over full-screen apps.
final class CursorZoomOverlay {

    /// Everything you might want to tweak about the look and feel.
    struct Style {
        /// How many times bigger than normal the cursor gets.
        var peakScale: CGFloat = 5
        /// How long the big cursor stays after the last bit of shaking.
        var holdAfterLastShake: TimeInterval = 0.7
        /// How long the shrink-back takes.
        var zoomOutDuration: TimeInterval = 0.4
        /// Spring used for the pop. Lower damping = bouncier.
        var springStiffness: CGFloat = 300
        var springDamping: CGFloat = 20
        /// A ripple that spreads out from the cursor when the effect starts.
        var pulseRing = true
    }
    var style = Style()

    private enum State { case hidden, holding, zoomingOut }
    private var state = State.hidden

    /// Big enough for the largest zoom and the ping ring.
    private let windowSize: CGFloat = 480
    private let window: NSWindow
    private let arrow = CursorSprite.makeArrowLayer()
    private let ring = CursorSprite.makeRingLayer()

    private var followTimer: Timer?
    private var holdTimer: Timer?
    private var holdDeadline: CFTimeInterval = 0
    private var lastOrigin = NSPoint.zero
    /// Bumped whenever a new animation takes over, so stale completions can be ignored.
    private var generation = 0

    init() {
        let frame = NSRect(x: 0, y: 0, width: windowSize, height: windowSize)
        let view = NSView(frame: frame)
        view.wantsLayer = true

        // The window's centre is always the cursor's hotspot.
        let centre = CGPoint(x: windowSize / 2, y: windowSize / 2)
        ring.position = centre
        arrow.position = centre
        view.layer?.addSublayer(ring)
        view.layer?.addSublayer(arrow)

        window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = view
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true          // clicks go straight through
        window.isReleasedWhenClosed = false
        window.canHide = false
        window.animationBehavior = .none
        window.level = .screenSaver               // above full-screen apps and the Dock
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    }

    // MARK: Triggers

    /// Call whenever the pointer is being shaken. Cheap to call many times a second.
    func shakeDetected() {
        switch state {
        case .holding:
            holdDeadline = max(holdDeadline, CACurrentMediaTime() + style.holdAfterLastShake)
        case .hidden, .zoomingOut:
            present(holdFor: style.holdAfterLastShake)
        }
    }

    /// Plays the effect once without a shake (menu item, `--demo`).
    func flash(holdFor seconds: TimeInterval = 1.4) {
        if state == .holding {
            holdDeadline = max(holdDeadline, CACurrentMediaTime() + seconds)
        } else {
            present(holdFor: seconds)
        }
    }

    // MARK: Zoom in

    private func present(holdFor hold: TimeInterval) {
        generation += 1
        let wasHidden = state == .hidden

        moveWindowToCursor()
        if wasHidden {
            window.orderFrontRegardless()
            startFollowing()
        }

        // Start from wherever the sprite is *right now*, so interrupting a
        // zoom-out in the middle glides back up instead of jumping.
        let fromScale = visibleScale()
        let fromOpacity = visibleOpacity()

        let peak = style.peakScale
        setModel(scale: peak, opacity: 1)
        arrow.removeAllAnimations()

        let spring = CASpringAnimation(keyPath: "transform.scale")
        spring.fromValue = fromScale
        spring.toValue = peak
        spring.mass = 1
        spring.stiffness = style.springStiffness
        spring.damping = style.springDamping
        spring.duration = spring.settlingDuration
        arrow.add(spring, forKey: "zoom")

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = fromOpacity
        fade.toValue = 1
        fade.duration = 0.08
        arrow.add(fade, forKey: "fade")

        if wasHidden && style.pulseRing { pingRing() }

        state = .holding
        holdDeadline = CACurrentMediaTime() + hold
        armHoldTimer()
    }

    private func pingRing() {
        ring.removeAllAnimations()

        let expand = CABasicAnimation(keyPath: "path")
        expand.fromValue = CursorSprite.circle(radius: CursorSprite.ringStartRadius)
        expand.toValue = CursorSprite.circle(radius: CursorSprite.ringEndRadius)

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.9
        fade.toValue = 0

        let group = CAAnimationGroup()
        group.animations = [expand, fade]
        group.duration = 0.7
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ring.add(group, forKey: "ping")
    }

    // MARK: Zoom out

    private func dismiss() {
        guard state == .holding else { return }
        generation += 1
        let myGeneration = generation
        state = .zoomingOut

        let fromScale = visibleScale()
        let fromOpacity = visibleOpacity()
        let duration = style.zoomOutDuration
        setModel(scale: 1, opacity: 0)
        arrow.removeAllAnimations()

        let shrink = CABasicAnimation(keyPath: "transform.scale")
        shrink.fromValue = fromScale
        shrink.toValue = 1
        shrink.duration = duration
        shrink.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)

        // Stay solid while shrinking, then fade out the last third. By then the
        // sprite is the same size as the real cursor, so the hand-off is invisible.
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [fromOpacity, fromOpacity, 0]
        fade.keyTimes = [0, 0.65, 1]
        fade.duration = duration

        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in
            guard let self, self.generation == myGeneration else { return }
            self.finishHiding()
        }
        arrow.add(shrink, forKey: "zoom")
        arrow.add(fade, forKey: "fade")
        CATransaction.commit()
    }

    private func finishHiding() {
        state = .hidden
        stopFollowing()
        window.orderOut(nil)
    }

    // MARK: Hold timer

    /// One timer for the whole hold, re-armed until the deadline really passes.
    /// (Shake events arrive hundreds of times a second; creating a timer for
    /// each would be wasteful.)
    private func armHoldTimer() {
        holdTimer?.invalidate()
        let remaining = max(holdDeadline - CACurrentMediaTime(), 0.01)
        holdTimer = Timer.scheduledTimer(withTimeInterval: remaining, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.holdTimer = nil
            if CACurrentMediaTime() < self.holdDeadline - 0.005 {
                self.armHoldTimer()
            } else {
                self.dismiss()
            }
        }
    }

    // MARK: Following the pointer

    private func startFollowing() {
        followTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.moveWindowToCursor()
        }
        RunLoop.main.add(timer, forMode: .common)   // keep following while menus are open
        followTimer = timer
    }

    private func stopFollowing() {
        followTimer?.invalidate()
        followTimer = nil
    }

    private func moveWindowToCursor() {
        let mouse = NSEvent.mouseLocation
        let origin = NSPoint(x: mouse.x - windowSize / 2, y: mouse.y - windowSize / 2)
        guard origin != lastOrigin else { return }
        lastOrigin = origin
        window.setFrameOrigin(origin)
    }

    // MARK: Layer helpers

    private func setModel(scale: CGFloat, opacity: Float) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        arrow.transform = CATransform3DMakeScale(scale, scale, 1)
        arrow.opacity = opacity
        CATransaction.commit()
    }

    /// The scale currently on screen (mid-animation values included).
    private func visibleScale() -> CGFloat {
        let layer = arrow.presentation() ?? arrow
        return CGFloat((layer.value(forKeyPath: "transform.scale") as? NSNumber)?.doubleValue ?? 1)
    }

    private func visibleOpacity() -> Float {
        (arrow.presentation() ?? arrow).opacity
    }
}
