import AppKit
import ServiceManagement

/// The menu-bar icon and its drop-down menu.
final class StatusMenu: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private let settings: Settings
    private let findNow: () -> Void
    private let settingsChanged: () -> Void

    init(settings: Settings, findNow: @escaping () -> Void, settingsChanged: @escaping () -> Void) {
        self.settings = settings
        self.findNow = findNow
        self.settingsChanged = settingsChanged
        super.init()

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "cursorarrow.rays", accessibilityDescription: "Pointer Pop")
            if button.image == nil { button.title = "⌖" }
        }
        menu.delegate = self
        statusItem.menu = menu
    }

    // The menu is rebuilt each time it opens, so checkmarks are always current.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        menu.addItem(item("Find Cursor Now", #selector(findCursorNow)))
        menu.addItem(.separator())

        let enabled = item("Shake to Find Cursor", #selector(toggleEnabled))
        enabled.state = settings.isEnabled ? .on : .off
        menu.addItem(enabled)

        let sensitivity = NSMenuItem(title: "Sensitivity", action: nil, keyEquivalent: "")
        sensitivity.submenu = NSMenu()
        for option in Sensitivity.allCases {
            let entry = item(option.title, #selector(pickSensitivity(_:)), object: option)
            entry.state = option == settings.sensitivity ? .on : .off
            sensitivity.submenu?.addItem(entry)
        }
        menu.addItem(sensitivity)

        let size = NSMenuItem(title: "Zoom Size", action: nil, keyEquivalent: "")
        size.submenu = NSMenu()
        for option in ZoomSize.allCases {
            let entry = item(option.title, #selector(pickSize(_:)), object: option)
            entry.state = option == settings.zoomSize ? .on : .off
            size.submenu?.addItem(entry)
        }
        menu.addItem(size)

        menu.addItem(.separator())
        let login = item("Launch at Login", #selector(toggleLaunchAtLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Pointer Pop", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    private func item(_ title: String, _ action: Selector, object: Any? = nil) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        entry.representedObject = object
        return entry
    }

    // MARK: Actions

    @objc private func findCursorNow() {
        // Wait for the menu to finish closing so the effect isn't clipped by it.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [findNow] in findNow() }
    }

    @objc private func toggleEnabled() {
        settings.isEnabled.toggle()
        settingsChanged()
    }

    @objc private func pickSensitivity(_ sender: NSMenuItem) {
        guard let option = sender.representedObject as? Sensitivity else { return }
        settings.sensitivity = option
        settingsChanged()
    }

    @objc private func pickSize(_ sender: NSMenuItem) {
        guard let option = sender.representedObject as? ZoomSize else { return }
        settings.zoomSize = option
        settingsChanged()
        findCursorNow()   // show the new size straight away
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }
}
