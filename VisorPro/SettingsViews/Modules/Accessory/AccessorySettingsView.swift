import SwiftUI

struct AccessorySettingsView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    let deviceName: String

    // We use a local state to bind to, and sync it with MediaKeyManager
    @State private var settings: AccessoryDeviceSettings = AccessoryDeviceSettings()
    @State private var expandedThresholds: Set<UUID> = []
    @State private var isFullyChargedExpanded: Bool = false
    @State private var showForgetConfirmation: Bool = false

    private var isHeadphones: Bool {
        let lower = deviceName.lowercased()
        return lower.contains("airpod") || lower.contains("headphone") || lower.contains("ear") || lower.contains("buds") || lower.contains("headset")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(deviceName)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .center)

                    Text("Module Configuration")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.leading, 4)

                    VStack(spacing: 0) {
                        CustomSettingsRow(icon: "power", iconColor: .green, title: "Enable Accessory Tracking", subtitle: "When disabled, VisorPro completely ignores connection events for this accessory") {
                            Toggle("", isOn: $settings.enableOverlay)
                                .labelsHidden()
                                .onChange(of: settings.enableOverlay) { _, _ in saveSettings() }
                        }
                    }
                    .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                    .cornerRadius(10)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                }

                if settings.enableOverlay {
                    VStack(alignment: .center) {
                        Text("Preview")
                            .font(.headline)
                            .foregroundColor(.secondary)

                        ZStack {
                            PreviewBackgroundView()

                            HStack(spacing: 20) {
                                BluetoothOverlayView(isPreview: true, previewIsAccessory: true, previewIsConnected: true, previewDeviceName: deviceName)
                                    .applyTheme(mediaKeyManager.overlayTheme)

                                if overlaySizeMode != .big {
                                    BluetoothOverlayView(isPreview: true, previewIsAccessory: true, previewIsConnected: false, previewDeviceName: deviceName)
                                        .applyTheme(mediaKeyManager.overlayTheme)
                                }
                            }
                            .scaleEffect(0.85)
                        }
                        .frame(minHeight: 180)
                        .padding(.horizontal)
                    }
                    .padding(.top, 10)
                    .padding(.bottom, 10)

                    AccessoryComponentsOverviewSection(deviceName: deviceName)
                        .padding(.bottom, 16)

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Overlay Content")
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .padding(.leading, 4)

                        VStack(spacing: 0) {
                            CustomSettingsRow(icon: "battery.100", iconColor: .green, title: "Show Battery", subtitle: "Display battery percentage in the expanded overlay") {
                                Toggle("", isOn: $settings.showBattery)
                                    .labelsHidden()
                                    .disabled(settings.showBattery && !settings.showDetails)
                                    .onChange(of: settings.showBattery) { _, _ in saveSettings() }
                            }

                            Divider().padding(.leading, 40)

                            CustomSettingsRow(icon: "info.circle", iconColor: .blue, title: "Show Details", subtitle: "Display device details like MAC address and firmware in the expanded overlay") {
                                Toggle("", isOn: $settings.showDetails)
                                    .labelsHidden()
                                    .disabled(settings.showDetails && !settings.showBattery)
                                    .onChange(of: settings.showDetails) { _, _ in saveSettings() }
                            }
                        }
                        .toggleStyle(.switch)
                        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                    }
                    .padding(.bottom, 16)

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Overlay Triggers")
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .padding(.leading, 4)

                        // 1. Connection Group
                        VStack(alignment: .leading, spacing: 4) {
                            Text("CONNECTION")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.secondary)
                                .padding(.leading, 12)

                            VStack(spacing: 0) {
                                CustomSettingsRow(icon: "link", iconColor: .blue, title: "On Connect", subtitle: "Show overlay and play sound when connected") {
                                    HStack(spacing: 8) {
                                        if settings.notifyOnConnect {
                                            if mediaKeyManager.overlayColorMode == "custom" {
                                                ColorPickerControl(selectedColor: $settings.colorOnConnect)
                                                    .onChange(of: settings.colorOnConnect) { _, _ in saveSettings() }
                                            }
                                            if !isHeadphones {
                                                SoundPickerControl(selectedSound: $settings.soundOnConnect)
                                                    .onChange(of: settings.soundOnConnect) { _, _ in saveSettings() }
                                            }
                                        }
                                        Toggle("", isOn: $settings.notifyOnConnect)
                                            .labelsHidden()
                                            .onChange(of: settings.notifyOnConnect) { _, _ in saveSettings() }
                                    }
                                }

                                Divider().padding(.leading, 40)

                                CustomSettingsRow(icon: "link.badge.plus", iconColor: .orange, title: "On Disconnect", subtitle: "Show overlay and play sound when disconnected") {
                                    HStack(spacing: 8) {
                                        if settings.notifyOnDisconnect {
                                            if !isHeadphones {
                                                SoundPickerControl(selectedSound: $settings.soundOnDisconnect)
                                                    .onChange(of: settings.soundOnDisconnect) { _, _ in saveSettings() }
                                            }
                                        }
                                        Toggle("", isOn: $settings.notifyOnDisconnect)
                                            .labelsHidden()
                                            .onChange(of: settings.notifyOnDisconnect) { _, _ in saveSettings() }
                                    }
                                }

                                if deviceName.lowercased().contains("airpod") || deviceName.lowercased().contains("beats") {
                                    Divider().padding(.leading, 40)

                                    CustomSettingsRow(icon: "arrow.right.arrow.left", iconColor: .purple, title: "On Audio Transfer", subtitle: "Show overlay when audio transfers to another device") {
                                        HStack(spacing: 8) {
                                            if settings.notifyOnSmartRouting {
                                                if mediaKeyManager.overlayColorMode == "custom" {
                                                    ColorPickerControl(selectedColor: $settings.colorOnSmartRouting)
                                                        .onChange(of: settings.colorOnSmartRouting) { _, _ in saveSettings() }
                                                }
                                            }
                                            Toggle("", isOn: $settings.notifyOnSmartRouting)
                                                .labelsHidden()
                                                .onChange(of: settings.notifyOnSmartRouting) { _, _ in saveSettings() }
                                        }
                                    }

                                    Divider().padding(.leading, 40)

                                    CustomSettingsRow(icon: "airpodspro.chargingcase.wireless.fill", iconColor: .blue, title: "On Case Opened", subtitle: "Show battery overlay when case lid is opened") {
                                        HStack(spacing: 8) {
                                            if mediaKeyManager.overlayColorMode == "custom" {
                                                ColorPickerControl(selectedColor: $settings.colorOnCaseOpen)
                                                    .onChange(of: settings.colorOnCaseOpen) { _, _ in saveSettings() }
                                            }
                                            if settings.notifyOnCaseOpen {
                                                SoundPickerControl(selectedSound: $settings.soundOnCaseOpen)
                                                    .onChange(of: settings.soundOnCaseOpen) { _, _ in saveSettings() }
                                            }
                                            Toggle("", isOn: $settings.notifyOnCaseOpen)
                                                .labelsHidden()
                                                .onChange(of: settings.notifyOnCaseOpen) { _, _ in saveSettings() }
                                        }
                                    }

                                    if settings.notifyOnCaseOpen {
                                        Divider().padding(.leading, 40)

                                        CustomSettingsRow(icon: "timer", iconColor: .blue, title: "Case Overlay Duration", subtitle: "Auto-dismiss after delay or remain visible while case is open") {
                                            Picker("", selection: $settings.caseOpenBehavior) {
                                                Text("Auto-hide after delay").tag("autoHide")
                                                Text("Keep visible while open").tag("persistent")
                                            }
                                            .pickerStyle(.menu)
                                            .frame(width: 190)
                                            .onChange(of: settings.caseOpenBehavior) { _, newBehavior in
                                                saveSettings()
                                                if newBehavior == "persistent" {
                                                    mediaKeyManager.cancelOverlayHide(for: "airpodsGroupBattery")
                                                } else {
                                                    mediaKeyManager.scheduleOverlayHide(for: "airpodsGroupBattery")
                                                }
                                            }
                                        }

                                        if mediaKeyManager.effectiveOverlayStyle == "system" || mediaKeyManager.effectiveOverlayStyle == "classic" {
                                            Divider().padding(.leading, 40)

                                            let isSys = (mediaKeyManager.effectiveOverlayStyle == "system")
                                            let standardLabel = isSys ? "Glass Pill" : "Classic Overlay"
                                            let subtitle = isSys ? "Choose between standard glass pill or iOS-style bottom card" : "Choose between classic overlay or iOS-style bottom card"

                                            CustomSettingsRow(icon: "iphone.gen3", iconColor: .indigo, title: "Case Overlay Style", subtitle: subtitle) {
                                                Picker("", selection: $settings.caseOpenStyle) {
                                                    Text(standardLabel).tag("glass")
                                                    Text("iOS Card").tag("iosCard")
                                                }
                                                .pickerStyle(.segmented)
                                                .frame(width: 210)
                                                .onChange(of: settings.caseOpenStyle) { _, _ in saveSettings() }
                                            }
                                        }
                                    }
                                }
                            }
                            .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                            .cornerRadius(10)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                        }

                        // 2. Battery Group
                        AccessoryBatteryAlertsSection(
                            deviceName: deviceName,
                            settings: $settings,
                            expandedThresholds: $expandedThresholds,
                            isFullyChargedExpanded: $isFullyChargedExpanded,
                            onSave: saveSettings
                        )

                        let lowerName = deviceName.lowercased()
                        if lowerName.contains("airpod") || lowerName.contains("beats") {
                            // 3. Listening Modes Group
                            VStack(alignment: .leading, spacing: 4) {
                                Text("LISTENING MODES")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 12)

                                VStack(spacing: 0) {
                                    CustomSettingsRow(icon: "earbuds.case.fill", iconColor: .indigo, title: "Noise Cancellation", subtitle: "Show overlay for ANC mode") {
                                        if mediaKeyManager.overlayColorMode == "custom" {
                                            ColorPickerControl(selectedColor: $settings.colorOnAirPodsANC)
                                                .onChange(of: settings.colorOnAirPodsANC) { _, _ in saveSettings() }
                                        }

                                        Toggle("", isOn: $mediaKeyManager.notifyOnAirPodsANC).labelsHidden()
                                    }
                                    Divider().padding(.leading, 40)
                                    CustomSettingsRow(icon: "earbuds", iconColor: .indigo, title: "Transparency", subtitle: "Show overlay for transparency mode") {
                                        if mediaKeyManager.overlayColorMode == "custom" {
                                            ColorPickerControl(selectedColor: $settings.colorOnAirPodsTransparency)
                                                .onChange(of: settings.colorOnAirPodsTransparency) { _, _ in saveSettings() }
                                        }

                                        Toggle("", isOn: $mediaKeyManager.notifyOnAirPodsTransparency).labelsHidden()
                                    }
                                    Divider().padding(.leading, 40)
                                    CustomSettingsRow(icon: "earbuds.case", iconColor: .indigo, title: "Adaptive Audio", subtitle: "Show overlay for adaptive mode") {
                                        if mediaKeyManager.overlayColorMode == "custom" {
                                            ColorPickerControl(selectedColor: $settings.colorOnAirPodsAdaptive)
                                                .onChange(of: settings.colorOnAirPodsAdaptive) { _, _ in saveSettings() }
                                        }

                                        Toggle("", isOn: $mediaKeyManager.notifyOnAirPodsAdaptive).labelsHidden()
                                    }
                                    Divider().padding(.leading, 40)
                                    CustomSettingsRow(icon: "airpods", iconColor: .indigo, title: "Off", subtitle: "Show overlay for off mode") {
                                        if mediaKeyManager.overlayColorMode == "custom" {
                                            ColorPickerControl(selectedColor: $settings.colorOnAirPodsOff)
                                                .onChange(of: settings.colorOnAirPodsOff) { _, _ in saveSettings() }
                                        }

                                        Toggle("", isOn: $mediaKeyManager.notifyOnAirPodsOff).labelsHidden()
                                    }
                                }
                                .toggleStyle(.switch)
                                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                                .cornerRadius(10)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                            }
                        }
                    }
                }

                Button(action: {
                    showForgetConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "trash")
                        Text("Forget Accessory")
                    }
                    .foregroundColor(.red)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                }
                .buttonStyle(.plain)
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.red.opacity(0.3), lineWidth: 1))
                .padding(.top, 16)
            }
            .toggleStyle(.switch)
            .padding(24)
        }
        .alert("Forget \"\(deviceName)\"?", isPresented: $showForgetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Forget", role: .destructive) {
                mediaKeyManager.forgetAccessory(name: deviceName)
            }
        } message: {
            Text("Are you sure you want to forget this device? All custom settings and battery history for this device will be removed.")
        }
        .onAppear {
            self.settings = mediaKeyManager.airPodsSettings(for: deviceName)
        }
        .onChange(of: deviceName) { _, newDevice in
            self.settings = mediaKeyManager.airPodsSettings(for: newDevice)
        }
    }

    private func saveSettings() {
        var dict = mediaKeyManager.accessorySettings
        dict[deviceName] = settings
        if deviceName.lowercased().contains("airpod") {
            OverlayStateRelay.shared.airpodsDeviceName = deviceName
            UserDefaults.standard.set(deviceName, forKey: "airpodsDeviceName")
        }
        mediaKeyManager.accessorySettings = dict
    }
}
