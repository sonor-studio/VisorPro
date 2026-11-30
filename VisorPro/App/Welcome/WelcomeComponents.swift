import SwiftUI

struct WelcomeStepBadge: View {
    let color: Color
    let icon: String

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(color)
                .frame(width: 56, height: 56)
            Image(systemName: icon)
                .font(.system(size: 26))
                .foregroundColor(.white)
        }
        .padding(.bottom, 4)
    }
}

struct WelcomeStepShell<Content: View>: View {
    let badgeColor: Color
    let badgeIcon: String
    let title: String
    let subtitle: String
    var contentSpacing: CGFloat = 12
    var headerBottomPadding: CGFloat = 8
    var bottomSpacerMinLength: CGFloat = 16
    let onBack: () -> Void
    let onContinue: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: contentSpacing) {
                Spacer(minLength: 0)

                WelcomeStepBadge(color: badgeColor, icon: badgeIcon)

                VStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 24, weight: .bold, design: .rounded))

                    Text(subtitle)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.bottom, headerBottomPadding)

                content()

                Spacer(minLength: bottomSpacerMinLength)
            }
            .frame(maxHeight: .infinity)

            HStack(spacing: 16) {
                Button(action: onBack) {
                    Text("Back")
                        .font(.headline)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button(action: onContinue) {
                    Text("Continue")
                        .font(.headline)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
        .padding(.bottom, 50)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct FeatureRow: View {
    let icon: String
    let color: Color
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct MockDeviceRowView: View {
    let name: String
    let isCurrent: Bool

    var body: some View {
        HStack {
            Text(name)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.primary)
                .lineLimit(1)
            Spacer()
            if isCurrent {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.blue)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.clear)
        .contentShape(Rectangle())
    }
}
