import SwiftUI

struct DeviceRowView: View {
    let device: (id: UInt32, name: String)
    let isCurrent: Bool
    var tintColor: Color = .blue
    var icon: String? = nil
    let onSelect: () -> Void
    @State private var isHovering: Bool = false
    @Environment(\.isSystemOverlayStyle) private var isSystemStyle
    @Environment(\.isClassicOverlayStyle) private var isClassicStyle
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 18)
                }
                Text(device.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Spacer()
                if isCurrent {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor((isSystemStyle || isClassicStyle) ? .primary : tintColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Group {
                    if isSystemStyle {
                        Capsule()
                            .fill(isHovering ? Color.primary.opacity(0.10) : Color.clear)
                    } else {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isHovering ? Color.primary.opacity(0.08) : Color.clear)
                    }
                }
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .transition(.identity)
        .pointingHandCursor()
        .onHoverExact { hovering in
            withAnimation(.easeInOut(duration: 0.12)) { isHovering = hovering }
        }
    }
}
