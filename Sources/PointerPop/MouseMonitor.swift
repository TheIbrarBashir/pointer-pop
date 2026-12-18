import AppKit

/// Watches the pointer across the whole system, whichever app is in front.
final class MouseMonitor {
    /// Called for every pointer move with its screen position and a monotonic timestamp.
    var onMove: ((CGPoint, TimeInterval) -> Void)?
    private var monitor: Any?

    var isRunning: Bool { monitor != nil }

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            // mouseLocation is in global screen coordinates, the same space window frames use.
            self?.onMove?(NSEvent.mouseLocation, event.timestamp)
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
