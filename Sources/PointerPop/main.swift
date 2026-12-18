import AppKit

// Menu-bar-only app: no Dock icon, no windows of its own.
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let delegate = AppDelegate()
app.delegate = delegate
app.run()
