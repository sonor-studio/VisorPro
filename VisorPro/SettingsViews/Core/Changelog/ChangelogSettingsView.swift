import SwiftUI
import AppKit

struct ChangelogSettingsView: View {
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header Area
                HStack(alignment: .top, spacing: 16) {
                    if let appIcon = NSImage(named: NSImage.applicationIconName) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 56, height: 56)
                            .cornerRadius(12)
                            .shadow(color: Color.black.opacity(0.1), radius: 2, y: 1)
                    } else {
                        Image(systemName: "app.fill")
                            .resizable()
                            .frame(width: 56, height: 56)
                            .foregroundColor(.blue)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("What's New")
                            .font(.system(size: 22, weight: .bold))

                        Text("Recent updates, new features, and improvements.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)

                        Text("Installed Version: \(appVersion)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(4)
                            .padding(.top, 2)
                    }

                    Spacer()
                }
                .padding(.bottom, 16)

                Divider()
                    .padding(.bottom, 32)

                ChangelogV2_1_1View()
                Divider().padding(.vertical, 32)
                ChangelogV2_1_0View()
                Divider().padding(.vertical, 32)
                ChangelogV2_0_4View()
                Divider().padding(.bottom, 32)
                ChangelogV2_0_3View()
                Divider().padding(.bottom, 32)
                ChangelogV2_0_2View()
                Divider().padding(.bottom, 32)
                ChangelogV2_0_1View()
                Divider().padding(.bottom, 32)
                ChangelogV2_0_0View()
                Divider().padding(.bottom, 32)
                ChangelogV1_3_2View()
                Divider().padding(.bottom, 32)
                ChangelogV1_3_1View()
                Divider().padding(.bottom, 32)
                ChangelogV1_3_0View()
                Divider().padding(.vertical, 32)
                ChangelogV1_2_0View()
                Divider().padding(.vertical, 32)
                ChangelogV1_1_0View()
            }
            .padding(32)
        }
        .environment(\.overlayForcedStyle, "default")
        .environment(\.overlayForcedMinimal, false)
        .environment(\.disableOverlayPreviewInteraction, true)
    }
}
