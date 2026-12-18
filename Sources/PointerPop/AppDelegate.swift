import AppKit
import PointerPopCore

/// Wires the pieces together:  mouse moves → shake detector → zoom overlay.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = Settings.shared
    private let monitor = MouseMonitor()
    private let overlay = CursorZoomOverlay()
    private var detector = ShakeDetector()
    private var statusMenu: StatusMenu?

    func applicationDidFinishLaunching(_ notification: Notification) {
        monitor.onMove = { [weak self] point, time in
            guard let self else { return }
            if self.detector.add(point, at: time) {
                self.overlay.shakeDetected()
            }
        }

        statusMenu = StatusMenu(
            settings: settings,
            findNow: { [weak self] in self?.overlay.flash() },
            settingsChanged: { [weak self] in self?.applySettings() }
        )
        applySettings()

        // Handy for testing the effect without shaking: `PointerPop --demo`
        if CommandLine.arguments.contains("--demo") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.overlay.flash(holdFor: 2)
            }
        }
    }

    /// Pushes the saved preferences into the live pieces.
    private func applySettings() {
        detector = ShakeDetector(config: settings.sensitivity.shakeConfig)
        overlay.style.peakScale = CGFloat(settings.zoomSize.rawValue)
        if settings.isEnabled { monitor.start() } else { monitor.stop() }
    }
}
