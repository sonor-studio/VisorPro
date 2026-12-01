import SwiftUI

struct DateSettingsView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @ObservedObject private var permissionManager = PermissionManager.shared
    @AppStorage("dateOverlayPosition") private var dateOverlayPosition: String = "top"
    @AppStorage("overlayPositionMode") private var overlayPositionMode: String = "custom"
    @AppStorage("dateAllowExpansion") private var dateAllowExpansion: Bool = true
    @AppStorage("dateFormatOption") private var dateFormatOption: String = "EEE, d MMMM yyyy"
    
    @AppStorage("dateShowDayOfYear") private var showDayOfYear: Bool = true
    @AppStorage("dateShowWeekOfYear") private var showWeekOfYear: Bool = true
    @AppStorage("dateShowDaysLeft") private var showDaysLeft: Bool = true
    
    @AppStorage("dateCountdownTarget") private var countdownTarget: String = "None"
    @AppStorage("dateCustomCountdownDate") private var customCountdownDate: Double = Date().timeIntervalSince1970
    
    @AppStorage("dateShowCalendarEvents") private var showCalendarEvents: Bool = false
    
    private var moduleColor: Color {
        OverlayColorManager.shared.parseColor("Emerald")
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Date Module")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Text("Module Configuration")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.leading, 4)
                        
                    VStack(spacing: 0) {
                        CustomSettingsRow(icon: "power", iconColor: moduleColor, title: "Enable Date Module", subtitle: "Show an overlay when a new day begins at midnight") {
                            Toggle("", isOn: $mediaKeyManager.enableDate).labelsHidden()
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

                if mediaKeyManager.enableDate {
                    VStack(alignment: .center) {
                        Text("Preview")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        ZStack {
                            PreviewBackgroundView()
                            
                            DateOverlayView(isPreview: true).applyTheme(mediaKeyManager.overlayTheme)
                                .scaleEffect(0.85)
                        }
                        .frame(minHeight: 180)
                        .padding(.horizontal)
                    }
                    .padding(.top, 20)
                    
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Overlay Settings")
                                .font(.headline)
                                .foregroundColor(.secondary)
                                .padding(.top, 10)
                                .padding(.bottom, 4)
                                .padding(.leading, 4)
                            
                            VStack(spacing: 0) {
                                CustomSettingsRow(icon: "calendar", iconColor: moduleColor, title: "Notify on New Day", subtitle: "Show date and play sound when a new day begins") {
                                    HStack(spacing: 8) {
                                        SoundPickerControl(selectedSound: $mediaKeyManager.soundOnDateChange)
                                        if mediaKeyManager.overlayColorMode == "custom" {
                                            ColorPickerControl(selectedColor: $mediaKeyManager.colorOnDateChange)
                                        }
                                    }
                                }
                                
                                Divider().padding(.leading, 40)
                                
                                CustomSettingsRow(icon: "textformat", iconColor: moduleColor, title: "Date Format", subtitle: "Choose how the date is displayed") {
                                    Picker("", selection: $dateFormatOption) {
                                        Text("Fri, 11 September 2026").tag("EEE, d MMMM yyyy")
                                        Text("Fri, 11 Sep 2026").tag("EEE, d MMM yyyy")
                                        Text("11 September 2026").tag("d MMMM yyyy")
                                        Text("Sep 11, 2026").tag("MMM d, yyyy")
                                        Text("11.09.2026").tag("dd.MM.yyyy")
                                        Text("11/09/2026").tag("dd/MM/yyyy")
                                        Text("09/11/2026").tag("MM/dd/yyyy")
                                        Text("2026-09-11").tag("yyyy-MM-dd")
                                    }
                                    .pickerStyle(.menu)
                                    .labelsHidden()
                                    .frame(width: 180)
                                }
                            }
                            .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                            )
                            
                            VStack(alignment: .leading, spacing: 0) {
                                Text("Expanded Details")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                    .padding(.top, 10)
                                    .padding(.bottom, 4)
                                    .padding(.leading, 4)
                                
                                VStack(spacing: 0) {
                                    CustomSettingsRow(icon: "number.circle", iconColor: moduleColor, title: "Day of Year", subtitle: "Show the current day out of 365/366") {
                                        Toggle("", isOn: $showDayOfYear).toggleStyle(SwitchToggleStyle(tint: moduleColor)).labelsHidden()
                                    }
                                    Divider().padding(.leading, 40)
                                    CustomSettingsRow(icon: "calendar.badge.clock", iconColor: moduleColor, title: "Week of Year", subtitle: "Show the current week number") {
                                        Toggle("", isOn: $showWeekOfYear).toggleStyle(SwitchToggleStyle(tint: moduleColor)).labelsHidden()
                                    }
                                    Divider().padding(.leading, 40)
                                    CustomSettingsRow(icon: "hourglass", iconColor: moduleColor, title: "Days Left", subtitle: "Show days remaining in the current year") {
                                        Toggle("", isOn: $showDaysLeft).toggleStyle(SwitchToggleStyle(tint: moduleColor)).labelsHidden()
                                    }
                                    Divider().padding(.leading, 40)
                                    CustomSettingsRow(icon: "timer", iconColor: moduleColor, title: "Countdown", subtitle: "Show days left until a specific date") {
                                         Picker("", selection: $countdownTarget) {
                                             Text("None").tag("None")
                                             Text("Christmas").tag("Christmas")
                                             Text("Easter").tag("Easter")
                                             Text("Halloween").tag("Halloween")
                                             Text("Valentine's Day").tag("Valentine's Day")
                                             Text("Start of Spring").tag("Spring Start")
                                             Text("Start of Summer").tag("Summer Start")
                                             Text("Start of Autumn").tag("Autumn Start")
                                             Text("Start of Winter").tag("Winter Start")
                                             Text("Custom Date").tag("Custom")
                                         }
                                        .pickerStyle(.menu)
                                        .labelsHidden()
                                        .frame(width: 140)
                                    }
                                    if countdownTarget == "Custom" {
                                        Divider().padding(.leading, 40)
                                        CustomSettingsRow(icon: "calendar.badge.plus", iconColor: moduleColor, title: "Custom Date", subtitle: "Select your custom target date") {
                                            DatePicker("", selection: Binding(get: {
                                                Date(timeIntervalSince1970: customCountdownDate)
                                            }, set: { newDate in
                                                customCountdownDate = newDate.timeIntervalSince1970
                                            }), displayedComponents: .date)
                                            .labelsHidden()
                                            .frame(width: 140)
                                        }
                                    }
                                    Divider().padding(.leading, 40)
                                    if permissionManager.isCalendarAuthorized {
                                        CustomSettingsRow(icon: "calendar.day.timeline.left", iconColor: moduleColor, title: "Calendar Events", subtitle: "Show today's events from Calendar") {
                                            Toggle("", isOn: $showCalendarEvents)
                                                .toggleStyle(SwitchToggleStyle(tint: moduleColor))
                                                .labelsHidden()
                                        }
                                    } else {
                                        CustomSettingsRow(icon: "calendar.day.timeline.left", iconColor: .gray, title: "Calendar Events", subtitle: "Show today's events from Calendar (Full Calendar permission required)") {
                                            Toggle("", isOn: .constant(false))
                                                .toggleStyle(SwitchToggleStyle(tint: moduleColor))
                                                .labelsHidden()
                                                .disabled(true)
                                        }
                                        
                                        Divider().padding(.leading, 48)
                                        
                                        InlinePermissionCard(
                                            permissionType: "Calendar",
                                            icon: "lock.fill",
                                            color: moduleColor,
                                            title: "Full Calendar Access Required",
                                            description: "Full access to your Calendar is required to display upcoming events.",
                                            isNotDetermined: permissionManager.isCalendarNotDetermined,
                                            isDenied: permissionManager.isCalendarDenied,
                                            onGrantRequested: {
                                                permissionManager.requestCalendarPermission()
                                            }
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
                            }
                            
                            if mediaKeyManager.isExpansionEnabledForCurrentStyle {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Behavior")
                                        .font(.headline)
                                        .foregroundColor(.secondary)
                                        .padding(.leading, 4)
                                    
                                    VStack(spacing: 0) {
                                        CustomSettingsRow(icon: "arrow.up.left.and.arrow.down.right", iconColor: moduleColor, title: "Allow Expansion", subtitle: "Allow overlay to expand and show calendar & countdown details") {
                                            Toggle("", isOn: $dateAllowExpansion).labelsHidden()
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
                            }
                            
                            Group {
                                if overlayPositionMode == "custom" && mediaKeyManager.supportsOverlayPosition {
                                    Text("Overlay Position")
                                        .font(.headline)
                                        .foregroundColor(.secondary)
                                        .padding(.top, 10)
                                        .padding(.leading, 4)
                                
                                    PositionPickerGroup(selection: $dateOverlayPosition)
                                }
                            }
                            .padding(.bottom, 12)
                        }
                        .padding(.horizontal)
                    }
                } else {
                    DisabledModuleView(icon: "power", title: "Date Module is Disabled", description: "Turn on the module to configure date overlays.")
                }
                Spacer()
            }
            .padding(.vertical, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            permissionManager.refresh()
            if dateFormatOption.contains("EEEE") {
                dateFormatOption = dateFormatOption.replacingOccurrences(of: "EEEE", with: "EEE")
            }
            if countdownTarget == "New Year" {
                countdownTarget = "Christmas"
            }
        }
    }
}
