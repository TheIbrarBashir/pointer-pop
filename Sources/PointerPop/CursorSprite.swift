import AppKit
import QuartzCore

/// The visual pieces of the effect. They are vector shapes, so they stay
/// perfectly sharp however far they are zoomed.
///
/// Every layer puts its origin on the cursor's hotspot (the arrow's tip) and
/// uses an anchor point of (0, 0), so scaling a layer grows it *from the tip*
/// and the tip never drifts away from the real pointer.
enum CursorSprite {

    // MARK: Arrow

    /// A macOS-style arrow: tip at the origin, body extending down and to the right.
    static func arrowPath() -> CGPath {
        let outline = [
            CGPoint(x: 0, y: 0),        // tip (hotspot)
            CGPoint(x: 0, y: -16),
            CGPoint(x: 3.6, y: -12.6),
            CGPoint(x: 6.2, y: -18.6),  // tail
            CGPoint(x: 8.6, y: -17.6),
            CGPoint(x: 6.0, y: -11.8),
            CGPoint(x: 11, y: -11.8),
        ]
        let path = CGMutablePath()
        path.addLines(between: outline)
        path.closeSubpath()
        return path
    }

    static func makeArrowLayer() -> CAShapeLayer {
        let layer = hotspotLayer()
        layer.path = arrowPath()
        layer.fillColor = NSColor.black.cgColor
        layer.strokeColor = NSColor.white.cgColor
        layer.lineWidth = 1.3
        layer.lineJoin = .round
        layer.shadowColor = NSColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 1.5
        layer.shadowOffset = CGSize(width: 0, height: -1)
        return layer
    }

    // MARK: Ping ring

    static let ringStartRadius: CGFloat = 10
    static let ringEndRadius: CGFloat = 150

    static func circle(radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2),
               transform: nil)
    }

    /// A ring that ripples outward from the cursor, like a sonar ping.
    static func makeRingLayer() -> CAShapeLayer {
        let layer = hotspotLayer()
        layer.path = circle(radius: ringStartRadius)
        layer.fillColor = nil
        layer.strokeColor = NSColor.controlAccentColor.cgColor
        layer.lineWidth = 4
        return layer
    }

    // MARK: Shared

    private static func hotspotLayer() -> CAShapeLayer {
        let layer = CAShapeLayer()
        layer.bounds = CGRect(x: 0, y: 0, width: 1, height: 1)
        layer.anchorPoint = .zero
        layer.opacity = 0
        return layer
    }
}
