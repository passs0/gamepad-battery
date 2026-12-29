import AppKit
import GamepadBatteryCore
import ServiceManagement
import SwiftUI

public struct MenuView: View {
    @ObservedObject var manager: ControllerManager
    @State private var launchAtLogin: Bool = (SMAppService.mainApp.status == .enabled)
    public var previewControllers: [ControllerDevice]?
    public var onOpenSettings: (() -> Void)?
    public var onCheckUpdates: (() -> Void)?
    public var onQuit: (() -> Void)?
    public var onDismiss: (() -> Void)?

    private var activeControllers: [ControllerDevice] {
        previewControllers ?? manager.controllers
    }

    public init(
        manager: ControllerManager? = nil,
        previewControllers: [ControllerDevice]? = nil,
        onOpenSettings: (() -> Void)? = nil,
        onCheckUpdates: (() -> Void)? = nil,
        onQuit: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.manager = manager ?? .shared
        self.previewControllers = previewControllers
        self.onOpenSettings = onOpenSettings
        self.onCheckUpdates = onCheckUpdates
        self.onQuit = onQuit
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(alignment: .firstTextBaseline) {
                Text("Game Controllers")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 8)

            insetDivider

            // Controllers List or Empty State
            Group {
                if activeControllers.count > 3 {
                    ScrollView {
                        controllersListContent
                    }
                    .frame(maxHeight: 180)
                } else {
                    controllersListContent
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)

            insetDivider

            // Options
            VStack(alignment: .leading, spacing: 2) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Low Battery Alert")
                            .font(.body)
                            .foregroundStyle(.primary)

                        Spacer()

                        Text("\(manager.lowBatteryThreshold)%")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    Slider(
                        value: Binding(
                            get: { Double(manager.lowBatteryThreshold) },
                            set: { manager.lowBatteryThreshold = Int($0) }
                        ),
                        in: 5...35,
                        step: 5
                    )
                    .controlSize(.small)
                    .tint(.accentColor)
                    .accessibilityLabel("Low Battery Alert Threshold")
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                ToggleRow(
                    title: "Notify at Full Charge",
                    isOn: $manager.notifyWhenFull
                )

                ToggleRow(
                    title: "Show Percentage",
                    isOn: $manager.showPercentageInMenuBar
                )

                ToggleRow(
                    title: "Launch at Login",
                    isOn: Binding(
                        get: { launchAtLogin },
                        set: { newValue in
                            setLaunchAtLogin(enabled: newValue)
                        }
                    )
                )
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)

            insetDivider

            // Footer
            VStack(alignment: .leading, spacing: 2) {
                if let onOpenSettings {
                    HoverMenuRow(action: onOpenSettings) {
                        Text("Game Controller Settings…")
                            .font(.body)
                    }
                }

                if let onCheckUpdates {
                    HoverMenuRow(action: onCheckUpdates) {
                        Text("Check for Updates…")
                            .font(.body)
                    }
                }

                if onOpenSettings != nil || onCheckUpdates != nil {
                    Divider()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                }

                HoverMenuRow {
                    if let onQuit {
                        onQuit()
                    } else {
                        NSApplication.shared.terminate(nil)
                    }
                } label: {
                    Text("Quit Gamepad Battery")
                        .font(.body)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
        }
        .frame(width: 300)
        .background(FlushMenuBarPositioner())
        .onAppear {
            manager.refreshControllers()
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            manager.refreshControllers()
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }

    private var insetDivider: some View {
        Divider()
            .padding(.horizontal, 14)
    }

    private var controllersListContent: some View {
        VStack(alignment: .leading, spacing: 2) {
            if activeControllers.isEmpty {
                emptyStateView
            } else {
                ForEach(activeControllers) { controller in
                    controllerRow(controller)
                }
            }
        }
    }

    // MARK: - Controller Row
    private func controllerRow(_ controller: ControllerDevice) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.primary.opacity(0.11))
                    .frame(width: 26, height: 26)

                Image(systemName: controller.brand.iconName)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.primary)
            }

            VStack(alignment: .leading, spacing: 1.5) {
                Text(controller.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.88)

                HStack(spacing: 4) {
                    Image(systemName: controller.batterySymbolName)
                        .font(.caption2)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(
                            controller.isLowBattery ? .red :
                            (controller.isCharging || controller.isFull ? .green : .secondary)
                        )

                    Text(statusLabel(for: controller))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            if let percent = controller.batteryPercent {
                Text("\(percent)%")
                    .font(.subheadline.weight(.medium).monospacedDigit())
                    .foregroundStyle(controller.isLowBattery ? .red : .secondary)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func statusLabel(for controller: ControllerDevice) -> String {
        if controller.isCharging {
            return "Charging"
        } else if controller.isFull {
            return "Full"
        } else if let estimate = controller.estimatedRemainingTime {
            return "Connected · \(estimate)"
        } else {
            return "Connected"
        }
    }

    // MARK: - Empty State
    private var emptyStateView: some View {
        Text("No Controllers Connected")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
    }

    private func setLaunchAtLogin(enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("Failed to update launch at login: \(error)")
        }
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
    }
}

// MARK: - Shared Menu Bar Popover Components

private struct ToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.body)
                .foregroundStyle(.primary)

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(.accentColor)
                .accessibilityLabel(title)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
}

private struct HoverMenuRow<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            label()
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isHovered ? Color.primary.opacity(0.08) : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

private struct FlushMenuBarPositioner: NSViewRepresentable {
    func makeNSView(context: Context) -> AnchorView { AnchorView() }
    func updateNSView(_ nsView: AnchorView, context: Context) {
        nsView.snapToMenuBar()
    }

    final class AnchorView: NSView {
        nonisolated(unsafe) private var observers: [NSObjectProtocol] = []
        private weak var observedWindow: NSWindow?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard observedWindow !== window else {
                snapToMenuBar()
                return
            }
            clearObservers()
            observedWindow = window
            guard let window else { return }

            let center = NotificationCenter.default
            let names: [Notification.Name] = [
                NSWindow.didBecomeKeyNotification,
                NSWindow.didChangeOcclusionStateNotification,
                NSWindow.didResizeNotification,
                NSWindow.didMoveNotification
            ]
            for name in names {
                let token = center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated {
                        self?.snapToMenuBar()
                    }
                }
                observers.append(token)
            }
            snapToMenuBar()
        }

        override func viewWillDraw() {
            super.viewWillDraw()
            snapToMenuBar()
        }

        func snapToMenuBar() {
            guard let window, let screen = window.screen ?? NSScreen.main else { return }
            let targetMaxY = screen.visibleFrame.maxY
            let delta = targetMaxY - window.frame.maxY
            if delta > 0.25 && delta <= 16 {
                window.setFrameOrigin(NSPoint(x: window.frame.origin.x, y: targetMaxY - window.frame.height))
            }
        }

        private func clearObservers() {
            let center = NotificationCenter.default
            for token in observers {
                center.removeObserver(token)
            }
            observers.removeAll()
        }

        deinit {
            let center = NotificationCenter.default
            for token in observers {
                center.removeObserver(token)
            }
        }
    }
}
