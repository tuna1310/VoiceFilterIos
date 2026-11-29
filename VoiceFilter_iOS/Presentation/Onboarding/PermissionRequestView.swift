import SwiftUI

public struct PermissionRequestView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @ObservedObject private var permissionManager = PermissionManager.shared
    public let onPermissionsReady: () -> Void

    @State private var isRequesting = false

    public init(onPermissionsReady: @escaping () -> Void) {
        self.onPermissionsReady = onPermissionsReady
    }

    public var body: some View {
        let lang = settings.language

        ZStack {
            AppTheme.backgroundLight.ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(AppTheme.primaryBlue.opacity(0.12))
                        .frame(width: 96, height: 96)
                    Image(systemName: "mic.and.signal.meter.fill")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundColor(AppTheme.primaryBlue)
                }

                VStack(spacing: 8) {
                    Text(L10n.t("Permissions Required", vi: "Cấp Quyền Truy Cập", lang: lang))
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundColor(AppTheme.textPrimary)

                    Text(L10n.t("To get started, Voice Filter needs Microphone & Speech access. Front Camera is optional for AR selfie videos.", vi: "Để bắt đầu, Voice Filter cần quyền Micro & Nhận diện giọng nói. Camera trước là tùy chọn để quay video AR.", lang: lang))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                }

                VStack(spacing: 12) {
                    PermissionRowCard(
                        icon: "mic.fill",
                        title: L10n.t("Microphone (Required)", vi: "Microphone (Bắt buộc)", lang: lang),
                        subtitle: L10n.t("Listen and evaluate your English pronunciation in real time.", vi: "Thu giọng nói và đánh giá phát âm theo thời gian thực.", lang: lang),
                        granted: permissionManager.isMicrophoneAuthorized,
                        accent: .orange
                    )

                    PermissionRowCard(
                        icon: "waveform",
                        title: L10n.t("Speech Recognition (Required)", vi: "Nhận diện giọng nói (Bắt buộc)", lang: lang),
                        subtitle: L10n.t("On-device speech engine for zero-latency challenges.", vi: "Nhận diện ngay trên máy với độ trễ gần bằng 0.", lang: lang),
                        granted: permissionManager.isSpeechAuthorized,
                        accent: AppTheme.successGreen
                    )

                    PermissionRowCard(
                        icon: "camera.fill",
                        title: L10n.t("Front Camera (Optional)", vi: "Camera trước (Tùy chọn)", lang: lang),
                        subtitle: L10n.t("Record 9:16 selfie videos with 3D AR filters.", vi: "Quay video khuôn mặt 9:16 cùng hiệu ứng AR 3D.", lang: lang),
                        granted: permissionManager.isCameraAuthorized,
                        accent: AppTheme.primaryBlue
                    )
                }
                .padding(.horizontal, 20)

                Spacer()

                VStack(spacing: 12) {
                    Button(action: handleGrantTap) {
                        HStack(spacing: 8) {
                            if isRequesting {
                                ProgressView().tint(.white)
                            }
                            Text(
                                permissionManager.hasMinimumPlayablePermissions
                                    ? L10n.t("Continue", vi: "Tiếp Tục", lang: lang)
                                    : L10n.t("Grant & Continue", vi: "Cấp Quyền & Tiếp Tục", lang: lang)
                            )
                        }
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(AppTheme.primaryBlue)
                        .cornerRadius(27)
                    }
                    .disabled(isRequesting)

                    if permissionManager.microphoneStatus == .denied || permissionManager.speechStatus == .denied {
                        Button(action: { permissionManager.openAppSettings() }) {
                            Text(L10n.t("Open iOS Settings", vi: "Mở Cài Đặt iOS", lang: lang))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(AppTheme.primaryBlue)
                        }
                    }

                    Button(action: onPermissionsReady) {
                        Text(L10n.t("Continue without Camera", vi: "Chơi không cần Camera", lang: lang))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            permissionManager.checkAllPermissions()
        }
    }

    private func handleGrantTap() {
        if permissionManager.hasCorePermissions {
            onPermissionsReady()
            return
        }
        isRequesting = true
        permissionManager.requestAllCorePermissions { _ in
            isRequesting = false
            if permissionManager.hasMinimumPlayablePermissions {
                onPermissionsReady()
            }
        }
    }
}

private struct PermissionRowCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let granted: Bool
    let accent: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(accent)
                .frame(width: 44, height: 44)
                .background(accent.opacity(0.12))
                .cornerRadius(12)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Image(systemName: granted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 20))
                .foregroundColor(granted ? AppTheme.successGreen : Color(hex: 0xCBD5E1))
        }
        .padding(14)
        .background(AppTheme.surfaceWhite)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}
