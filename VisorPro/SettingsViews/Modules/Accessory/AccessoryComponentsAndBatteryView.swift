import SwiftUI

struct AccessoryComponentsOverviewSection: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    let deviceName: String

    private func batteryIcon(for percentage: Int) -> String {
        if percentage >= 85 { return "battery.100" }
        if percentage >= 60 { return "battery.75" }
        if percentage >= 35 { return "battery.50" }
        if percentage >= 15 { return "battery.25" }
        return "battery.0"
    }

    @ViewBuilder
    private func componentBatteryColumn(title: String, icon: String, iconSize: CGFloat, suffix: String, isAirPodsCharging: Bool) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: iconSize, weight: .light))
                .foregroundColor(.primary)
                .frame(height: 50)

            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)

                if let pct = mediaKeyManager.accessoryBatteryLevels["\(deviceName) (\(suffix))"] {
                    let isCharging = (OverlayStateRelay.shared.airpodsDeviceName == deviceName) ? isAirPodsCharging : (mediaKeyManager.accessoryBatteryCharging["\(deviceName) (\(suffix))"] == true)
                    if isCharging {
                        Image(systemName: "bolt.fill").font(.system(size: 11)).foregroundColor(.secondary)
                    } else {
                        Image(systemName: batteryIcon(for: pct)).font(.system(size: 11)).foregroundColor(.secondary)
                    }
                    Text("\(pct)%")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(.primary)
                } else {
                    Text("--%")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.3))
                }
            }
        }
        .frame(width: 90)
    }

    var body: some View {
        let hasComponents = mediaKeyManager.accessoryBatteryHistory.contains { $0.hasPrefix(deviceName) && $0 != deviceName }

        VStack(alignment: .leading, spacing: 12) {
            Text(hasComponents ? "Components Overview" : "Component Overview")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.leading, 4)

            if hasComponents {
                HStack {
                    Spacer()
                    componentBatteryColumn(
                        title: "Left",
                        icon: "airpodpro.left",
                        iconSize: 40,
                        suffix: "Left",
                        isAirPodsCharging: OverlayStateRelay.shared.airpodsLeftCharging
                    )
                    Spacer()
                    componentBatteryColumn(
                        title: "Case",
                        icon: "airpodspro.chargingcase.wireless.fill",
                        iconSize: 44,
                        suffix: "Case",
                        isAirPodsCharging: OverlayStateRelay.shared.airpodsCaseCharging
                    )
                    Spacer()
                    componentBatteryColumn(
                        title: "Right",
                        icon: "airpodpro.right",
                        iconSize: 40,
                        suffix: "Right",
                        isAirPodsCharging: OverlayStateRelay.shared.airpodsRightCharging
                    )
                    Spacer()
                }
                .padding(.vertical, 32)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
            } else {
                HStack(spacing: 16) {
                    let iconName = mediaKeyManager.peripheralIcons[deviceName] ?? MediaKeyManager.fallbackIcon(for: deviceName)
                    Image(systemName: iconName)
                        .font(.system(size: 24, weight: .regular))
                        .foregroundColor(.primary)
                        .frame(width: 48, height: 48)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(12)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(deviceName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.primary)

                        if let pct = mediaKeyManager.accessoryBatteryLevels[deviceName] {
                            let isCharging = mediaKeyManager.accessoryBatteryCharging[deviceName] == true
                            HStack(spacing: 4) {
                                if isCharging {
                                    Image(systemName: "bolt.fill").font(.system(size: 10))
                                    Text("Charging").font(.system(size: 12))
                                } else {
                                    Image(systemName: batteryIcon(for: pct)).font(.system(size: 10))
                                    Text("Battery").font(.system(size: 12))
                                }
                            }
                            .foregroundColor(.secondary)
                        } else {
                            Text("Status unknown")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }

                    Spacer()

                    if let pct = mediaKeyManager.accessoryBatteryLevels[deviceName] {
                        Text("\(pct)%")
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.primary)
                    } else {
                        Text("--%")
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.secondary.opacity(0.3))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
            }
        }
    }
}

struct AccessoryBatteryAlertsSection: View {
    let deviceName: String
    @Binding var settings: AccessoryDeviceSettings
    @Binding var expandedThresholds: Set<UUID>
    @Binding var isFullyChargedExpanded: Bool
    let onSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("BATTERY ALERTS")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.leading, 12)

            VStack(spacing: 0) {
                ForEach($settings.customThresholds) { $threshold in
                    let isExpanded = expandedThresholds.contains(threshold.id)
                    VStack(spacing: 0) {
                        CustomSettingsRow(icon: "bell", iconColor: .green, title: "Alert at \(threshold.percentage)%", subtitle: "Custom battery threshold") {
                            HStack(spacing: 8) {
                                Stepper(onIncrement: {
                                    let existing = settings.customThresholds.filter { $0.id != threshold.id }.map { $0.percentage }
                                    $threshold.wrappedValue.percentage = BatteryThreshold.nextIncrement(current: threshold.percentage, existing: existing)
                                }, onDecrement: {
                                    let existing = settings.customThresholds.filter { $0.id != threshold.id }.map { $0.percentage }
                                    $threshold.wrappedValue.percentage = BatteryThreshold.nextDecrement(current: threshold.percentage, existing: existing)
                                }) {
                                    Text("\(threshold.percentage)%")
                                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                                        .foregroundColor(.primary)
                                }
                                .frame(width: 80)
                                .disabled(settings.customThresholds.count >= 99)
                                .onChange(of: threshold.percentage) { _, _ in onSave() }

                                if threshold.isEnabled {
                                    SoundPickerControl(selectedSound: $threshold.sound)
                                        .onChange(of: threshold.sound) { _, _ in onSave() }
                                }

                                Toggle("", isOn: $threshold.isEnabled)
                                    .labelsHidden()
                                    .onChange(of: threshold.isEnabled) { _, _ in onSave() }

                                Button(action: {
                                    settings.customThresholds.removeAll { $0.id == threshold.id }
                                    onSave()
                                }) {
                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.plain)

                                Image(systemName: "chevron.down")
                                    .font(.system(size: 14, weight: .semibold))
                                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                                    .foregroundColor(.secondary)
                                    .frame(width: 20, height: 20)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                if isExpanded { expandedThresholds.remove(threshold.id) }
                                else { expandedThresholds.insert(threshold.id) }
                            }
                        }

                        if isExpanded {
                            VStack(spacing: 8) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Trigger Condition")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(.primary)
                                        Text("When should this alert activate?")
                                            .font(.system(size: 11))
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Picker("", selection: $threshold.triggerDirection) {
                                        Text("Any").tag("both")
                                        Text("Charge").tag("up")
                                        Text("Drain").tag("down")
                                    }
                                    .pickerStyle(.segmented)
                                    .fixedSize()
                                    .onChange(of: threshold.triggerDirection) { _, _ in onSave() }
                                }
                                .padding(.leading, 52)

                                if deviceName.lowercased().contains("airpods") {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Target Devices")
                                                .font(.system(size: 13, weight: .medium))
                                                .foregroundColor(.primary)
                                            Text("Which components trigger this alert?")
                                                .font(.system(size: 11))
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        HStack(spacing: 12) {
                                            Toggle("Left", isOn: $threshold.applyToLeft)
                                            Toggle("Case", isOn: $threshold.applyToCase)
                                            Toggle("Right", isOn: $threshold.applyToRight)
                                        }
                                        .toggleStyle(.checkbox)
                                        .font(.system(size: 11))
                                        .onChange(of: threshold.applyToLeft) { _, _ in onSave() }
                                        .onChange(of: threshold.applyToRight) { _, _ in onSave() }
                                        .onChange(of: threshold.applyToCase) { _, _ in onSave() }
                                    }
                                    .padding(.leading, 52)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.bottom, 12)
                        }
                    }
                    Divider().padding(.leading, 40)
                }

                VStack(spacing: 0) {
                    CustomSettingsRow(icon: "battery.100", iconColor: .green, title: "Fully charged", subtitle: "Show when reaching full charge") {
                        HStack(spacing: 8) {
                            if settings.notifyOn100Percent {
                                SoundPickerControl(selectedSound: $settings.soundOn100Percent)
                                    .onChange(of: settings.soundOn100Percent) { _, _ in onSave() }
                            }
                            Toggle("", isOn: $settings.notifyOn100Percent)
                                .labelsHidden()
                                .onChange(of: settings.notifyOn100Percent) { _, _ in onSave() }

                            if deviceName.lowercased().contains("airpods") {
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 14, weight: .semibold))
                                    .rotationEffect(.degrees(isFullyChargedExpanded ? 180 : 0))
                                    .foregroundColor(.secondary)
                                    .frame(width: 20, height: 20)
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if deviceName.lowercased().contains("airpods") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isFullyChargedExpanded.toggle()
                            }
                        }
                    }

                    if isFullyChargedExpanded {
                        VStack(spacing: 8) {
                            if deviceName.lowercased().contains("airpods") {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Target Devices")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(.primary)
                                        Text("Which components trigger this alert?")
                                            .font(.system(size: 11))
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    HStack(spacing: 12) {
                                        Toggle("Left", isOn: $settings.apply100PercentToLeft)
                                        Toggle("Case", isOn: $settings.apply100PercentToCase)
                                        Toggle("Right", isOn: $settings.apply100PercentToRight)
                                    }
                                    .toggleStyle(.checkbox)
                                    .font(.system(size: 11))
                                    .onChange(of: settings.apply100PercentToLeft) { _, _ in onSave() }
                                    .onChange(of: settings.apply100PercentToRight) { _, _ in onSave() }
                                    .onChange(of: settings.apply100PercentToCase) { _, _ in onSave() }
                                }
                                .padding(.leading, 52)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 12)
                    }
                }

                Divider().padding(.leading, 40)

                let isMaxReached = settings.customThresholds.count >= 99

                Button(action: {
                    withAnimation {
                        let existing = settings.customThresholds.map { $0.percentage }
                        let nextPct = BatteryThreshold.nextAvailablePercentage(existing: existing)
                        settings.customThresholds.append(BatteryThreshold(percentage: nextPct, sound: "None", isEnabled: true))
                        onSave()
                    }
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Custom Alert")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .foregroundColor(isMaxReached ? .gray : .blue)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(isMaxReached)
                .pointingHandCursor()
            }
            .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
        }
    }
}
