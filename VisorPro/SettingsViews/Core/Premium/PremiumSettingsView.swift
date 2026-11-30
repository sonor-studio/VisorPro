import SwiftUI
import AppKit

struct PremiumSettingsView: View {
    @State private var showingCheckout = false
    @State private var showingActivation = false
    @State private var isKeyCopied = false
    @StateObject private var licenseManager = PolarLicenseManager()

    @AppStorage("PremiumLicenseKey") private var savedLicenseKey = ""
    @AppStorage("licenseActivationDate") private var activationDate = ""
    @AppStorage("licenseActivationId") private var activationId = ""

    private var buyButton: some View {
        Button(action: { showingCheckout = true }) {
            HStack(spacing: 8) {
                Image(systemName: "cart.fill")
                Text("Buy Premium")
                    .fontWeight(.semibold)
            }
            .foregroundColor(.black)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.white)
            .cornerRadius(8)
            .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
        }
        .buttonStyle(PlainButtonStyle())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // HERO CARD
                VStack(alignment: .leading, spacing: 12) {
                    if savedLicenseKey.isEmpty {
                        // Header
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(.white)
                                .font(.system(size: 16))
                                .padding(8)
                                .background(Color.green)
                                .cornerRadius(8)

                            Text("VISORPRO PREMIUM")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                                .tracking(1.5)
                        }

                        // Slogan
                        Text("Your workspace, unleashed.")
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundColor(.primary)
                            .padding(.top, 4)

                        // Description
                        Text("Elevate your Mac experience with pro-level trackers, multi-display support, and absolute freedom over your overlays.")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineSpacing(2)
                            .padding(.trailing, 40)
                            .padding(.bottom, 6)

                        // Features Row
                        HStack(spacing: 16) {
                            FeatureBadge(icon: "creditcard", text: "Single purchase")
                            FeatureBadge(icon: "infinity", text: "Lifetime validity")
                            FeatureBadge(icon: "arrow.triangle.2.circlepath", text: "All future updates")
                        }
                        .padding(.vertical, 8)

                        // Buy Button & Activation
                        VStack(alignment: .leading, spacing: 8) {
                            buyButton

                            Text("One-time payment • Secure checkout")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 6)

                        // Already have a key
                        Button(action: {
                            showingActivation = true
                        }) {
                            Text("I already have a license key")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .underline()
                        }
                        .buttonStyle(PlainButtonStyle())
                        .padding(.top, 12)
                    } else {
                        // ACTIVE LICENSE VIEW
                        VStack(alignment: .leading, spacing: 20) {
                            // Header
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(.green)
                                    .shadow(color: Color.green.opacity(0.3), radius: 5, x: 0, y: 3)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("VisorPro Premium")
                                        .font(.system(size: 22, weight: .bold))
                                        .foregroundColor(.primary)

                                    Text("License is currently active on this Mac.")
                                        .font(.system(size: 13))
                                        .foregroundColor(.secondary)
                                }
                            }

                            Divider()
                                .opacity(0.5)

                            // Info Grid
                            VStack(spacing: 12) {
                                LicenseInfoRow(title: "Plan", value: "Lifetime License", icon: "infinity")
                                LicenseInfoRow(title: "Status", value: "Active", icon: "checkmark.circle.fill", valueColor: .green)
                                LicenseInfoRow(title: "Updates", value: "Included", icon: "arrow.triangle.2.circlepath")
                                if !activationDate.isEmpty {
                                    LicenseInfoRow(title: "Activated", value: activationDate, icon: "calendar")
                                }
                            }
                            .padding(.vertical, 4)

                            // Key Field
                            VStack(alignment: .leading, spacing: 6) {
                                Text("License Key")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.secondary)

                                HStack {
                                    Text(savedLicenseKey)
                                        .font(.system(size: 13, weight: .regular, design: .monospaced))
                                        .foregroundColor(.primary)
                                        // No truncation, let it wrap or scale
                                        .lineLimit(2)
                                        .minimumScaleFactor(0.8)

                                    Spacer()

                                    Button(action: {
                                        NSPasteboard.general.clearContents()
                                        NSPasteboard.general.setString(savedLicenseKey, forType: .string)
                                        withAnimation {
                                            isKeyCopied = true
                                        }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                            withAnimation {
                                                isKeyCopied = false
                                            }
                                        }
                                    }) {
                                        Image(systemName: isKeyCopied ? "checkmark" : "doc.on.doc")
                                            .font(.system(size: 12))
                                            .foregroundColor(isKeyCopied ? .green : .secondary)
                                            .padding(6)
                                            .background(Color.primary.opacity(0.05))
                                            .cornerRadius(6)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .help(isKeyCopied ? "Copied!" : "Copy license key")
                                }
                                .padding(12)
                                .background(Color(NSColor.windowBackgroundColor).opacity(0.4))
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
                                )
                            }

                            HStack {
                                Text("Thank you for supporting VisorPro!")
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)

                                Spacer()

                                Button(action: {
                                    Task {
                                        if !activationId.isEmpty {
                                            _ = await licenseManager.deactivateKey(key: savedLicenseKey, activationId: activationId)
                                        }
                                        await MainActor.run {
                                            savedLicenseKey = ""
                                            activationId = ""
                                            activationDate = ""
                                        }
                                    }
                                }) {
                                    Text("Deactivate License")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.red)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.red.opacity(0.1))
                                        .cornerRadius(6)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            .padding(.top, 4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 10)
                    }
                }
                .padding(28)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
                )

                PremiumExtraFeaturesSection()

                Spacer(minLength: 20)
            }
            .padding(24)
        }
        .environment(\.overlayForcedStyle, "default")
        .environment(\.overlayForcedMinimal, false)
        // Removed rigid white background so the view inherits transparency from SettingsView
        .background(Color.clear)
        .sheet(isPresented: $showingCheckout) {
            VStack(spacing: 0) {
                HStack {
                    Button(action: {
                        NSWorkspace.shared.open(URL(string: "https://buy.polar.sh/polar_cl_PInjogqryIOSYRz17wX36JqBy15auEMjHYREM1Gspct")!)
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "safari")
                            Text("Open in Browser (For Apple Pay)")
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.blue)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.leading, 20)
                    .help("Open in Safari for Apple Pay support")

                    Spacer()
                    Button(action: { showingCheckout = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.gray)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding()
                }
                .background(Color(NSColor.controlBackgroundColor))
                Divider()
                CheckoutWebView(url: URL(string: "https://buy.polar.sh/polar_cl_PInjogqryIOSYRz17wX36JqBy15auEMjHYREM1Gspct")!)
            }
            .frame(width: 600, height: 600)
        }
        .sheet(isPresented: $showingActivation) {
            ActivationPopupView(
                isPresented: $showingActivation,
                licenseManager: licenseManager,
                savedLicenseKey: $savedLicenseKey
            )
        }
    }
}
