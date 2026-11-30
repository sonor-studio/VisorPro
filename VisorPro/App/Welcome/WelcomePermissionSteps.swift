import SwiftUI
import ApplicationServices
import ServiceManagement

struct WelcomeAutostartStepView: View {
    @Binding var launchAtLoginWelcome: Bool
    @Binding var launchAtLogin: Bool
    let onBack: () -> Void
    let onContinue: () -> Void

    var body: some View {
        WelcomeStepShell(
            badgeColor: .green,
            badgeIcon: "macwindow",
            title: "Launch at Login",
            subtitle: "Start VisorPro automatically when you turn on your Mac. You can always change this later in Settings.",
            headerBottomPadding: 16,
            onBack: onBack,
            onContinue: {
                if launchAtLoginWelcome {
                    do {
                        try SMAppService.mainApp.register()
                        launchAtLogin = true
                    } catch {
                    }
                } else {
                    do {
                        try SMAppService.mainApp.unregister()
                        launchAtLogin = false
                    } catch {
                    }
                }
                onContinue()
            }
        ) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Launch at login")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                    Text("Automatically start VisorPro when you log in.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Toggle("", isOn: $launchAtLoginWelcome)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.secondary.opacity(0.1))
            )
            .padding(.horizontal, 40)
        }
    }
}

struct WelcomePermissionsStepView: View {
    @Binding var hasCompletedWelcome: Bool
    let isTrusted: Bool
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Spacer(minLength: 0)

                WelcomeStepBadge(color: .orange, icon: "hand.raised.fill")

                VStack(spacing: 6) {
                    Text("Permissions Required")
                        .font(.system(size: 24, weight: .bold, design: .rounded))

                    Text("For VisorPro to work correctly in the background and respond to system media keys, Accessibility permissions must be granted.")
                        .multilineTextAlignment(.center)
                        .font(.body)
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 40)

                    Text("macOS requires these permissions to monitor function keys. Your data is completely secure.")
                        .multilineTextAlignment(.center)
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 40)
                }
                .padding(.bottom, 8)

                VStack(spacing: 10) {
                    if isTrusted {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.system(size: 36))
                            Text("Permissions granted!")
                                .font(.headline)

                            if !trustedAtLaunchGlobal {
                                Text("A restart is required for all features to work correctly.")
                                    .font(.footnote)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .transition(.scale.combined(with: .opacity))
                    } else {
                        VStack(spacing: 8) {
                            Button(action: {
                                let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
                                _ = AXIsProcessTrustedWithOptions(options)

                                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                                    NSWorkspace.shared.open(url)
                                }
                            }) {
                                HStack {
                                    Image(systemName: "gearshape.fill")
                                    Text("Open System Settings")
                                }
                                .padding(.horizontal, 20)
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)

                            Text("Find VisorPro in System Settings and enable the toggle next to the app icon.")
                                .font(.footnote)
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .transition(.opacity)
                    }
                }
                .frame(minHeight: 90)

                Spacer(minLength: 10)
            }
            .frame(maxHeight: .infinity)

            HStack(spacing: 16) {
                if !hasCompletedWelcome {
                    Button(action: onBack) {
                        Text("Back")
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }

                Button(action: {
                    hasCompletedWelcome = true
                    UserDefaults.standard.set(true, forKey: "hasCompletedWelcome")

                    if isTrusted && !trustedAtLaunchGlobal {
                        let process = Process()
                        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
                        process.arguments = ["-n", Bundle.main.bundlePath]
                        try? process.run()
                        NSApplication.shared.terminate(nil)
                    }
                }) {
                    Text((isTrusted && !trustedAtLaunchGlobal) ? "Relaunch" : "Finish")
                        .font(.headline)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!isTrusted)
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
        .padding(.bottom, 50)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
