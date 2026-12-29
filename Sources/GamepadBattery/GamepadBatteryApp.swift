import AppKit
import SwiftUI

@main
struct GamepadBatteryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var manager = ControllerManager.shared

    var body: some Scene {
        MenuBarExtra {
            MenuView(
                manager: manager,
                onOpenSettings: { appDelegate.openGameControllerSettings() },
                onCheckUpdates: { appDelegate.checkForUpdates() },
                onQuit: { NSApplication.shared.terminate(nil) }
            )
        } label: {
            MenuBarLabelView(manager: manager)
        }
        .menuBarExtraStyle(.window)

        Settings {
            EmptyView()
        }
    }
}

private struct MenuBarLabelView: View {
    @ObservedObject var manager: ControllerManager

    var body: some View {
        if let text = manager.statusItemText {
            HStack(spacing: 4) {
                Image(systemName: "gamecontroller")
                Text(text)
                    .monospacedDigit()
            }
        } else {
            Image(systemName: "gamecontroller")
        }
    }
}
