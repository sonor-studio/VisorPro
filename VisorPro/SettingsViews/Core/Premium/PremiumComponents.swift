import SwiftUI
import WebKit
import AppKit

// MARK: - Activation Popup View

struct ActivationPopupView: View {
    @Binding var isPresented: Bool
    @ObservedObject var licenseManager: PolarLicenseManager
    @Binding var savedLicenseKey: String

    @AppStorage("licenseActivationDate") private var activationDate = ""
    @AppStorage("licenseActivationId") private var activationId = ""
    @State private var inputKey = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Activate License")
                    .font(.headline)
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(PlainButtonStyle())
            }

            Text("Enter the license key you received after purchase.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)

            HStack {
                TextField("EA-XYZ-...", text: $inputKey)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .font(.system(.body, design: .monospaced))

                Button(action: {
                    if let clipboard = NSPasteboard.general.string(forType: .string) {
                        inputKey = clipboard
                    }
                }) {
                    Image(systemName: "doc.on.clipboard")
                }
                .help("Paste from clipboard")
            }

            if let error = licenseManager.errorMessage {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundColor(.red)
            }

            HStack {
                Link("Lost your key?", destination: URL(string: "https://polar.sh/sonor-studio/portal/request")!)
                    .font(.system(size: 11))
                Spacer()

                Button(action: {
                    Task {
                        let cleanKey = inputKey.trimmingCharacters(in: .whitespacesAndNewlines)
                        if let newActivationId = await licenseManager.activateKey(key: cleanKey) {
                            savedLicenseKey = cleanKey
                            activationId = newActivationId
                            if activationDate.isEmpty {
                                let formatter = DateFormatter()
                                formatter.dateStyle = .long
                                formatter.timeStyle = .none
                                activationDate = formatter.string(from: Date())
                            }
                            isPresented = false
                        }
                    }
                }) {
                    if licenseManager.isLoading {
                        ProgressView().controlSize(.small)
                            .frame(width: 60)
                    } else {
                        Text("Activate")
                            .frame(width: 60)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(inputKey.isEmpty || licenseManager.isLoading)
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}

// MARK: - Components

struct FeatureBadge: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11))
            Text(text)
                .font(.system(size: 11, weight: .medium))
        }
        .foregroundColor(.secondary)
    }
}

struct WidgetPreviewCard<Preview: View>: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @Environment(\.overlayForcedStyle) var overlayForcedStyle
    let title: String
    let description: String
    let preview: Preview

    var body: some View {
        let isClassic = (overlayForcedStyle ?? mediaKeyManager.effectiveOverlayStyle) == "classic"
        let cardPreviewHeight: CGFloat = isClassic ? 160 : 140
        let scale: CGFloat = isClassic ? 0.65 : 1.0

        VStack(alignment: .leading, spacing: 12) {
            // Preview Area
            ZStack {
                Color(NSColor.controlBackgroundColor).opacity(0.4)

                preview
                    .scaleEffect(scale)
            }
            .frame(height: cardPreviewHeight)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
            )
            .allowsHitTesting(false)

            // Text Area
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)

                Text(description)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)
        }
    }
}

// Simple WKWebView wrapper
struct CheckoutWebView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {
    }
}

struct LicenseInfoRow: View {
    let title: String
    let value: String
    let icon: String
    var valueColor: Color = .primary

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 13))
                .foregroundColor(.secondary)

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundColor(valueColor)

                Text(value)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(valueColor)
            }
        }
    }
}
