import SwiftUI
import Foundation

struct CameraOverlayView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @AppStorage("cameraAllowExpansion") private var cameraAllowExpansion: Bool = true
    @State private var isExpanded: Bool = false

    var isPreview: Bool = false
    var previewIsActive: Bool = true

    private var actualIsActive: Bool {
        isPreview ? previewIsActive : overlayState.isCameraActive
    }

    private var actionColor: Color {
        actualIsActive ? OverlayColorManager.shared.getOverlayColor(for: "colorOnCameraOn", defaultColor: .green) : .offStateGray
    }

    private var actionTitle: String {
        actualIsActive ? "Camera in Use" : "Camera Off"
    }

    var body: some View {
        let camPos = MediaKeyManager.shared.getOverlayPosition(for: "cameraOverlayPosition")
        let effectiveCamName = isPreview ? "FaceTime HD Camera" : (overlayState.activeCameraName.isEmpty ? "Camera" : overlayState.activeCameraName)
        let appBundle = isPreview ? "/System/Applications/FaceTime.app" : mediaKeyManager.activeCameraClientBundleID

        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: $isExpanded,
            showProgressBar: true,
            hasTimeoutProgress: true,
            timeoutEventId: overlayState.cameraEventId,
            barColor: actionColor,
            fillCenter: false,
            isMuted: false,
            customWidth: (MediaKeyManager.shared.effectiveOverlayStyle == "system") ? 208 : 260,
            customHeight: 56,
            supportDragGesture: false,
            isExpandable: actualIsActive && cameraAllowExpansion,
            expandUpwards: camPos.hasPrefix("bottom"),
            keepAliveId: "camera",
            minimalText: actionTitle,
            minimalIcon: actualIsActive ? "video.fill" : "video.slash.fill",
            systemTitle: effectiveCamName,
            systemSubtitle: actualIsActive ? "Active" : "Off",
            systemRightAppBundleId: actualIsActive ? appBundle : nil,
            baseContent: {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: actualIsActive ? "video.fill" : "video.slash.fill")
                        .font(.system(size: overlaySizeMode == .big ? 21 : 18, weight: .medium))
                        .foregroundColor(actualIsActive ? .primary : .secondary)
                        .frame(width: overlaySizeMode == .big ? 28 : 24)

                    VStack(alignment: .leading, spacing: 2) {
                        if overlaySizeMode == .big && actualIsActive {
                            let clientName = isPreview ? "FaceTime" : overlayState.activeCameraClientName
                            Text(clientName.isEmpty ? actionTitle : "\(actionTitle) • \(clientName)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        } else {
                            Text(actionTitle)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                        }

                        MarqueeText(text: isPreview ? "FaceTime HD Camera" : (overlayState.activeCameraName.isEmpty ? "Camera" : overlayState.activeCameraName), font: .system(size: overlaySizeMode == .big ? 15 : 14, weight: .semibold, design: .rounded), foregroundColor: .primary)
                    }

                    Spacer(minLength: 8)

                    if actualIsActive {
                        let path = isPreview ? "/System/Applications/FaceTime.app" : overlayState.activeCameraClientBundleID
                        CachedAppIconView(
                            path: path,
                            fallbackSystemName: isPreview ? "video.fill" : "app.fill",
                            fallbackColor: isPreview ? .green : .offStateGray,
                            size: 32
                        )
                    }
                }
                .padding(.leading, 23)
                .padding(.trailing, 20)
            },
            expandedContent: {
                VStack(spacing: 12) {
                    if isPreview || !overlayState.activeCameraClientName.isEmpty {
                        VStack(spacing: 12) {
                            Divider()
                                .padding(.horizontal, 16)

                            HStack(spacing: 12) {
                                let path = isPreview ? "/System/Applications/FaceTime.app" : overlayState.activeCameraClientBundleID
                                CachedAppIconView(
                                    path: path,
                                    fallbackSystemName: isPreview ? "video.fill" : "app.fill",
                                    fallbackColor: isPreview ? .green : .offStateGray,
                                    size: 36
                                )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Used by:")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundColor(.secondary)
                                    Text(isPreview ? "FaceTime" : overlayState.activeCameraClientName)
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                }

                                Spacer()
                            }
                            .padding(.horizontal, 20)

                            if isPreview || overlayState.activeCameraClientPID != nil {
                                Button(action: {
                                    if !isPreview, let pid = overlayState.activeCameraClientPID {
                                        let process = Process()
                                        process.launchPath = "/bin/kill"
                                        process.arguments = ["-9", "\(pid)"]
                                        try? process.run()

                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            isExpanded = false
                                        }
                                    }
                                }) {
                                    Text("Kill process")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(.primary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color.primary.opacity(0.1))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 20)
                                .pointingHandCursor()
                            }
                        }
                        .padding(.top, 4)
                    } else {
                        Text("No application information")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .padding(.top, 16)
                            .padding(.bottom, 8)
                    }
                }
            }
        )
        .onChange(of: isExpanded) { _, expanded in
            overlayState.isCameraExpanded = expanded
        }
        .onChange(of: actualIsActive) { _, isActive in
            if !isActive && isExpanded {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded = false
                }
            }
        }
        .onDisappear {
            if !isPreview {
                overlayState.isCameraExpanded = false
                overlayState.globalHoveredTypes.remove("camera")
                overlayState.actualHoveredTypes.remove("camera")
            }
        }
    }
}

struct LocationOverlayView: View {
    @EnvironmentObject var mediaKeyManager: MediaKeyManager
    @EnvironmentObject var overlayState: OverlayStateRelay
    @Environment(\.overlaySizeMode) private var overlaySizeMode
    @State private var isExpanded: Bool = false

    var isPreview: Bool = false
    var previewIsActive: Bool = true

    private var actualIsActive: Bool {
        isPreview ? previewIsActive : overlayState.isLocationActive
    }

    private var actionColor: Color {
        actualIsActive ? OverlayColorManager.shared.getOverlayColor(for: "colorOnLocationOn", defaultColor: Color(red: 0.0, green: 0.45, blue: 0.9)) : .offStateGray
    }

    private var actionTitle: String {
        actualIsActive ? "Location in Use" : "Location Off"
    }

    var body: some View {
        let locPos = MediaKeyManager.shared.getOverlayPosition(for: "locationOverlayPosition")

        return UniversalOverlayView(
            isPreview: isPreview,
            isExpanded: $isExpanded,
            showProgressBar: true,
            hasTimeoutProgress: true,
            timeoutEventId: overlayState.locationEventId,
            barColor: actionColor,
            fillCenter: false,
            isMuted: false,
            customWidth: (MediaKeyManager.shared.effectiveOverlayStyle == "system") ? 208 : 260,
            customHeight: 56,
            supportDragGesture: false,
            isExpandable: false,
            expandUpwards: locPos.hasPrefix("bottom"),
            keepAliveId: "location",
            minimalText: actionTitle,
            minimalIcon: actualIsActive ? "location.fill" : "location.slash.fill",
            baseContent: {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: actualIsActive ? "location.fill" : "location.slash.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(actualIsActive ? .primary : .secondary)
                        .frame(width: 24)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(actionTitle)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)

                        let displayedName = overlayState.activeLocationAppName.isEmpty ? "Location Services" : overlayState.activeLocationAppName
                        MarqueeText(text: isPreview ? "System Location" : displayedName, font: .system(size: 14, weight: .semibold, design: .rounded), foregroundColor: .primary)
                    }

                    Spacer(minLength: 8)
                }
                .padding(.leading, 23)
                .padding(.trailing, 20)
            },
            expandedContent: {
                EmptyView()
            }
        )
        .onDisappear {
            if !isPreview {
                overlayState.globalHoveredTypes.remove("location")
                overlayState.actualHoveredTypes.remove("location")
            }
        }
    }
}
