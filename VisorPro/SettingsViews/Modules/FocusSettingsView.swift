import SwiftUI
import TelemetryClient

struct FocusSettingsView: View {
    @AppStorage("PremiumLicenseKey") private var savedLicenseKey = ""
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @ObservedObject private var permissionManager = PermissionManager.shared
    @AppStorage("focusOverlayPosition") private var focusOverlayPosition: String = "top"
    @AppStorage("overlayPositionMode") private var overlayPositionMode: String = "custom"
    @AppStorage("focusDetailMode") private var focusDetailMode: Bool = false
    @AppStorage("focusAllowExpansion") private var focusAllowExpansion: Bool = true
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if !savedLicenseKey.isEmpty {
    VStack(alignment: .leading, spacing: 12) {
                        Text("Focus Module")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    
                        Text("Module Configuration")
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            CustomSettingsRow(icon: "power", iconColor: .purple, title: "Enable Focus Module", subtitle: "When disabled, VisorPro will not show an overlay when Focus Mode changes") {
                                Toggle("", isOn: $mediaKeyManager.enableFocus).labelsHidden()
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

                if mediaKeyManager.enableFocus || savedLicenseKey.isEmpty {
                    VStack(alignment: .center) {
                        Text("Preview")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        ZStack {
                            PreviewBackgroundView()
                            
                            HStack(spacing: 20) {
                                FocusOverlayView(isPreview: true, previewIsActive: true, previewModeName: focusDetailMode ? "Work" : "Focus")
                                    .applyTheme(mediaKeyManager.overlayTheme)
                                if overlaySizeMode != .big {
                                    FocusOverlayView(isPreview: true, previewIsActive: false, previewModeName: focusDetailMode ? "Work" : "Focus")
                                        .applyTheme(mediaKeyManager.overlayTheme)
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
                            Text("Data Mode")
                                .font(.headline)
                                .foregroundColor(.secondary)
                                .padding(.bottom, 4)
                                .padding(.leading, 4)
                                
                            VStack(spacing: 0) {
                                if permissionManager.isFullDiskAccessAuthorized {
                                    CustomSettingsRow(icon: "doc.text.magnifyingglass", iconColor: .purple, title: "Detailed Mode", subtitle: "Show exact Focus mode name (e.g. Work, Sleep)") {
                                        Toggle("", isOn: Binding(
                                            get: { focusDetailMode },
                                            set: { newValue in
                                                focusDetailMode = newValue
                                                mediaKeyManager.refreshFocusStatus()
                                                TelemetryHelper.signal("FocusDetailModeToggled", parameters: [
                                                    "enabled": newValue ? "true" : "false",
                                                    "focus_enabled": mediaKeyManager.enableFocus ? "true" : "false"
                                                ])
                                            }
                                        )).labelsHidden()
                                    }
                                } else {
                                    CustomSettingsRow(icon: "doc.text.magnifyingglass", iconColor: .gray, title: "Detailed Mode", subtitle: "Show exact Focus mode name (Full Disk Access required)") {
                                        Toggle("", isOn: .constant(false))
                                            .labelsHidden()
                                            .disabled(true)
                                    }
                                    
                                    Divider().padding(.leading, 48)
                                    
                                    InlinePermissionCard(
                                        permissionType: "FullDisk",
                                        icon: "lock.fill",
                                        color: .purple,
                                        title: "Full Disk Access Required",
                                        description: "Full Disk Access is required to read exact Focus Mode name.",
                                        isNotDetermined: false,
                                        isDenied: true,
                                        onGrantRequested: nil
                                    )
                                }
                            }
                            .toggleStyle(.switch)
                            .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                            )
                            
                            Text("Overlay Triggers")
                                .font(.headline)
                                .foregroundColor(.secondary)
                                .padding(.bottom, 4)
                                .padding(.leading, 4)
                        
                            VStack(spacing: 0) {
                                CustomSettingsRow(icon: "moon.fill", iconColor: .purple, title: "Focus Mode On", subtitle: "Show overlay when Focus Mode is activated") {
                                    HStack(spacing: 8) { 
                                        if mediaKeyManager.notifyOnFocusOn { 
                                            SoundPickerControl(selectedSound: $mediaKeyManager.soundOnFocusOn) 
                                        }
                                        Toggle("", isOn: $mediaKeyManager.notifyOnFocusOn).labelsHidden() 
                                    }
                                }
                                Divider().padding(.leading, 48)
                                CustomSettingsRow(icon: "moon.zzz", iconColor: .purple, title: "Focus Mode Off", subtitle: "Show overlay when Focus Mode is deactivated") {
                                    HStack(spacing: 8) { 
                                        if mediaKeyManager.notifyOnFocusOff { 
                                            SoundPickerControl(selectedSound: $mediaKeyManager.soundOnFocusOff) 
                                        }
                                        Toggle("", isOn: $mediaKeyManager.notifyOnFocusOff).labelsHidden() 
                                    }
                                }
                            }
                            .toggleStyle(.switch)
                            .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                            )
                            
                            Text("Reminders")
                                .font(.headline)
                                .foregroundColor(.secondary)
                                .padding(.bottom, 4)
                                .padding(.leading, 4)
                                
                            VStack(spacing: 0) {
                                CustomSettingsRow(
                                    icon: "bell.badge",
                                    iconColor: focusDetailMode ? .purple : .secondary,
                                    title: "Active Mode Reminder",
                                    subtitle: focusDetailMode ? "Periodically remind you that Focus Mode is still active" : "Requires Detailed Mode (Full Disk Access)"
                                ) {
                                    HStack(spacing: 8) {
                                        if mediaKeyManager.enableFocusReminder && focusDetailMode {
                                            Picker("", selection: $mediaKeyManager.focusReminderInterval) {
                                                Text("5 minutes").tag(5)
                                                Text("15 minutes").tag(15)
                                                Text("30 minutes").tag(30)
                                                Text("1 hour").tag(60)
                                            }
                                            .frame(width: 140)
                                            .labelsHidden()
                                        }
                                        Toggle("", isOn: $mediaKeyManager.enableFocusReminder)
                                            .labelsHidden()
                                            .disabled(!focusDetailMode)
                                    }
                                }
                            }
                            .opacity(focusDetailMode ? 1.0 : 0.6)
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
                                    CustomSettingsRow(icon: "arrow.up.left.and.arrow.down.right", iconColor: .purple, title: "Allow Expansion", subtitle: "Allow overlay to expand and show detailed focus mode status") {
                                        Toggle("", isOn: $focusAllowExpansion).labelsHidden()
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
                                
                                    PositionPickerGroup(selection: $focusOverlayPosition)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Spacer()
                } else {
                    DisabledModuleView(icon: "power", title: "Focus Module is Disabled", description: "Turn on the module to configure Focus overlays.")
                }
            }
            .padding(.vertical, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.clear)
        .onChange(of: focusDetailMode) { _, _ in
            mediaKeyManager.refreshFocusStatus()
        }
    }
}
