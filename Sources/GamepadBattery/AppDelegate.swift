import AppKit
import Foundation

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    private var wakeObserver: NSObjectProtocol?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupWakeObserver()
    }

    // MARK: - Actions

    public func openGameControllerSettings() {
        let extensionID =
            Bundle(path: "/System/Library/ExtensionKit/Extensions/GameControllerMacSettings.appex")?.bundleIdentifier
            ?? "com.apple.Game-Controllers-Settings.extension"

        if let url = URL(string: "x-apple.systempreferences:\(extensionID)") {
            NSWorkspace.shared.open(url)
        }
    }

    public func checkForUpdates() {
        UpdateChecker.check(repo: "passs0/gamepad-battery", appName: "Gamepad Battery")
    }

    private func setupWakeObserver() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                ControllerManager.shared.handleSystemWake()
            }
        }
    }

    deinit {
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }
    }
}
