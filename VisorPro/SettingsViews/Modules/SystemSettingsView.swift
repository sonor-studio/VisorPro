import SwiftUI

struct SystemSettingsView: View {
    @AppStorage("PremiumLicenseKey") private var savedLicenseKey = ""
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("showSystemModule") private var showSystemModule = true
    @AppStorage("overlayPositionMode") private var overlayPositionMode: String = "custom"
    @AppStorage("ramOverlayPosition") private var ramOverlayPosition: String = "top"
    @AppStorage("fanOverlayPosition") private var fanOverlayPosition: String = "bottom"
    @AppStorage("cpuOverlayPosition") private var cpuOverlayPosition: String = "top"
    @AppStorage("trashOverlayPosition") private var trashOverlayPosition: String = "top"
    @AppStorage("cpuAllowExpansion") private var cpuAllowExpansion: Bool = true
    @AppStorage("ramAllowExpansion") private var ramAllowExpansion: Bool = true
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if !savedLicenseKey.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("System Module")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    
                        Text("Module Configuration")
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            CustomSettingsRow(icon: "cpu", iconColor: .red, title: "Enable System Module", subtitle: "When disabled, VisorPro will not show system overlays") {
                                Toggle("", isOn: $showSystemModule).labelsHidden()
                            }
                        }
                        .toggleStyle(.switch)
                        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                        )
                        .onChange(of: showSystemModule) { _, isEnabled in
                            mediaKeyManager.showSystemModule = isEnabled
                            if !isEnabled {
                                withAnimation {
                                    mediaKeyManager.showRamIndicator = false
                                    mediaKeyManager.showCpuIndicator = false
                                }
                                mediaKeyManager.cpuAlertTriggered = false
                                RamObserver.shared.resetAlertFlag()
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                if showSystemModule || savedLicenseKey.isEmpty {
                    if showSystemModule {
                        VStack(alignment: .center) {
                            Text("Preview")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        
                            ZStack {
                                PreviewBackgroundView()
                            
                                HStack(spacing: 20) {
                                    CpuTemperatureOverlayView(isPreview: true).applyTheme(mediaKeyManager.overlayTheme)
                                        .id("\(mediaKeyManager.colorOnHighCpuTemp)_\(mediaKeyManager.overlayColorMode)")
                                    if overlaySizeMode != .big {
                                        RamOverlayView(isPreview: true).applyTheme(mediaKeyManager.overlayTheme)
                                            .id("\(mediaKeyManager.colorOnHighRam)_\(mediaKeyManager.overlayColorMode)")
                                    }
                                }
                                .scaleEffect(0.85)
                            }
                            .padding(.horizontal)
                        }
                        .padding(.top, 20)
                    
                        Divider()
                    
                        if savedLicenseKey.isEmpty {
                            PremiumLockedView()
                        } else {
                            VStack(alignment: .leading, spacing: 24) {
                                // CPU Alert Section
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("CPU Alert")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.primary)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                    
                                    Text("Overlay Triggers")
                                        .font(.headline)
                                        .foregroundColor(.secondary)
                                        .padding(.leading, 4)
                                
                                    VStack(spacing: 0) {
                                        CustomSettingsRow(icon: "thermometer", iconColor: .red, title: "High CPU Temp", subtitle: "Show overlay when CPU temperature is high") {
                                            HStack(spacing: 8) {
                                                if mediaKeyManager.notifyOnHighCpuTemp {
                                                    SoundPickerControl(selectedSound: $mediaKeyManager.soundOnHighCpuTemp)
                                                    if mediaKeyManager.overlayColorMode == "custom" { ColorPickerControl(selectedColor: $mediaKeyManager.colorOnHighCpuTemp) }
                                                }
                                                Toggle("", isOn: $mediaKeyManager.notifyOnHighCpuTemp).labelsHidden()
                                            }
                                        }
                                        if mediaKeyManager.notifyOnHighCpuTemp {
                                            Divider().padding(.leading, 48)
                                            HStack {
                                                Text("Threshold")
                                                    .font(.system(size: 13, weight: .medium))
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                Slider(value: $mediaKeyManager.highCpuTempThreshold, in: 60...100, step: 5)
                                                    .frame(width: 150)
                                                Text("\(Int(mediaKeyManager.highCpuTempThreshold))°C")
                                                    .font(.system(size: 13))
                                                    .foregroundColor(.secondary)
                                                    .frame(width: 45, alignment: .trailing)
                                            }
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 12)
                                        }
                                    }
                                    .toggleStyle(.switch)
                                    .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                                    )
                                    
                                    if mediaKeyManager.isExpansionEnabledForCurrentStyle {
                                        Text("Behavior")
                                            .font(.headline)
                                            .foregroundColor(.secondary)
                                            .padding(.leading, 4)
                                        
                                        VStack(spacing: 0) {
                                            CustomSettingsRow(icon: "arrow.up.left.and.arrow.down.right", iconColor: .red, title: "Allow Expansion", subtitle: "Allow overlay to expand and show temperature history chart") {
                                                Toggle("", isOn: $cpuAllowExpansion).labelsHidden()
                                            }
                                        }
                                        .toggleStyle(.switch)
                                        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                                        .cornerRadius(10)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                                        )
                                    }
                                    
                                    if overlayPositionMode == "custom" && mediaKeyManager.supportsOverlayPosition {
                                        Text("CPU Overlay Position")
                                            .font(.headline)
                                            .foregroundColor(.secondary)
                                            .padding(.top, 4)
                                            .padding(.leading, 4)
                                    
                                        PositionPickerGroup(selection: $cpuOverlayPosition)
                                    }
                                }
                                
                                Divider()
                                
                                // RAM Alert Section
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("RAM Alert")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.primary)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                
                                    Text("Overlay Triggers")
                                        .font(.headline)
                                        .foregroundColor(.secondary)
                                        .padding(.leading, 4)
                                
                                    VStack(spacing: 0) {
                                        CustomSettingsRow(icon: "memorychip", iconColor: .red, title: "High RAM Usage", subtitle: "Show overlay when RAM usage is high") {
                                            HStack(spacing: 8) {
                                                if mediaKeyManager.notifyOnHighRam {
                                                    SoundPickerControl(selectedSound: $mediaKeyManager.soundOnHighRam) 
                                                    if mediaKeyManager.overlayColorMode == "custom" { ColorPickerControl(selectedColor: $mediaKeyManager.colorOnHighRam) }
                                                }
                                                Toggle("", isOn: $mediaKeyManager.notifyOnHighRam).labelsHidden()
                                            }
                                        }
                                        if mediaKeyManager.notifyOnHighRam {
                                            Divider().padding(.leading, 48)
                                            HStack {
                                                Text("Threshold")
                                                Spacer()
                                                Text("\(Int(mediaKeyManager.highRamThreshold))%")
                                                    .foregroundColor(.secondary)
                                                    .frame(width: 40, alignment: .trailing)
                                                Slider(value: $mediaKeyManager.highRamThreshold, in: 70.0...95.0, step: 5.0)
                                                    .frame(width: 150)
                                            }
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 12)
                                        }
                                    }
                                    .toggleStyle(.switch)
                                    .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                                    )
                                    
                                    if mediaKeyManager.isExpansionEnabledForCurrentStyle {
                                        Text("Behavior")
                                            .font(.headline)
                                            .foregroundColor(.secondary)
                                            .padding(.leading, 4)
                                        
                                        VStack(spacing: 0) {
                                            CustomSettingsRow(icon: "arrow.up.left.and.arrow.down.right", iconColor: .red, title: "Allow Expansion", subtitle: "Allow overlay to expand and show top memory processes") {
                                                Toggle("", isOn: $ramAllowExpansion).labelsHidden()
                                            }
                                        }
                                        .toggleStyle(.switch)
                                        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                                        .cornerRadius(10)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                                        )
                                    }
                                    
                                    if overlayPositionMode == "custom" && mediaKeyManager.supportsOverlayPosition {
                                        Text("Overlay Position")
                                            .font(.headline)
                                            .foregroundColor(.secondary)
                                            .padding(.top, 4)
                                            .padding(.leading, 4)
                                        
                                        PositionPickerGroup(selection: $ramOverlayPosition)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.vertical, 24)
        }
    }
}
