import SwiftUI

struct DisplaySettingsView: View {
    @AppStorage("PremiumLicenseKey") private var savedLicenseKey = ""
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("displayOverlayPosition") private var displayOverlayPosition: String = "top"
    @AppStorage("overlayPositionMode") private var overlayPositionMode: String = "custom"
    @AppStorage("displayAllowExpansion") private var displayAllowExpansion: Bool = true
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if !savedLicenseKey.isEmpty {
    VStack(alignment: .leading, spacing: 12) {
                        Text("Displays Module")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    
                        Text("Module Configuration")
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            CustomSettingsRow(icon: "display", iconColor: .blue, title: "Enable Displays Module", subtitle: "When disabled, VisorPro will not show overlays when external monitors are plugged in") {
                                Toggle("", isOn: $mediaKeyManager.enableDisplay).labelsHidden()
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
                    .padding(.horizontal)
                }

                if mediaKeyManager.enableDisplay || savedLicenseKey.isEmpty {
                
                    if mediaKeyManager.enableDisplay {
                        VStack(alignment: .center) {
                            Text("Preview")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        
                            ZStack {
                                PreviewBackgroundView()
                            
                                HStack(spacing: 20) {
                                    DisplayOverlayView(isPreview: true, previewIsConnected: true).applyTheme(mediaKeyManager.overlayTheme)
                                    if overlaySizeMode != .big {
                                        DisplayOverlayView(isPreview: true, previewIsConnected: false).applyTheme(mediaKeyManager.overlayTheme)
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
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Overlay Triggers")
                                .font(.headline)
                                .foregroundColor(.secondary)
                                .padding(.bottom, 4)
                                .padding(.leading, 4)
                        
                            VStack(spacing: 0) {
                                CustomSettingsRow(icon: "display.2", iconColor: .blue, title: "Monitor Connected", subtitle: "Show overlay when a new screen is plugged in") {
                                    HStack(spacing: 8) { if mediaKeyManager.notifyOnDisplayConnect { SoundPickerControl(selectedSound: $mediaKeyManager.soundOnDisplayConnect) 
 if mediaKeyManager.overlayColorMode == "custom" { ColorPickerControl(selectedColor: $mediaKeyManager.colorOnDisplayConnect) } }
    Toggle("", isOn: $mediaKeyManager.notifyOnDisplayConnect).labelsHidden() }
                           
                                }
                                Divider().padding(.leading, 48)
                                CustomSettingsRow(icon: "macwindow.badge.plus", iconColor: .blue, title: "Mode Change", subtitle: "Show overlay when switching between extend and mirror") {
                                    HStack(spacing: 8) { if mediaKeyManager.notifyOnDisplayModeChange { SoundPickerControl(selectedSound: $mediaKeyManager.soundOnDisplayModeChange) 
 if mediaKeyManager.overlayColorMode == "custom" { ColorPickerControl(selectedColor: $mediaKeyManager.colorOnDisplayModeChange) } }
    Toggle("", isOn: $mediaKeyManager.notifyOnDisplayModeChange).labelsHidden() }
                           
                                }
                                Divider().padding(.leading, 48)
                                CustomSettingsRow(icon: "display", iconColor: .blue, title: "Monitor Disconnected", subtitle: "Show overlay when a screen is unplugged") {
                                    HStack(spacing: 8) { if mediaKeyManager.notifyOnDisplayDisconnect { SoundPickerControl(selectedSound: $mediaKeyManager.soundOnDisplayDisconnect) }
    Toggle("", isOn: $mediaKeyManager.notifyOnDisplayDisconnect).labelsHidden() }
                           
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
                                    .padding(.top, 10)
                                    .padding(.bottom, 4)
                                    .padding(.leading, 4)
                            
                                VStack(spacing: 0) {
                                    CustomSettingsRow(icon: "arrow.up.left.and.arrow.down.right", iconColor: .blue, title: "Allow Expansion", subtitle: "Allow overlay to expand and show display details") {
                                        Toggle("", isOn: $displayAllowExpansion).labelsHidden()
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
                        
                            Group {
                                if overlayPositionMode == "custom" && mediaKeyManager.supportsOverlayPosition {
                                Text("Overlay Position")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                    .padding(.top, 10)
                            
                                PositionPickerGroup(selection: $displayOverlayPosition)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                
                    Spacer()
            
                }
                } else {
                    DisabledModuleView(icon: "display", title: "Displays Module is Disabled", description: "Turn on the module to configure display overlays.")
                }
            }
            .padding(.vertical, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.clear)
    }
}
