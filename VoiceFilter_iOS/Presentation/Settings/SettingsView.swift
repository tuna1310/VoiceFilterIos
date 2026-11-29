import SwiftUI

public struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var vocabRepo: VocabularyRepository
    @ObservedObject private var soundManager = SoundEffectManager.shared
    @ObservedObject private var permissionManager = PermissionManager.shared

    public let onBack: () -> Void

    @State private var syncStatusMessage: String? = nil
    @State private var showCreditsDialog = false

    public init(onBack: @escaping () -> Void) {
        self.onBack = onBack
    }

    public var body: some View {
        let lang = settings.language

        ZStack {
            AppTheme.backgroundLight.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack(spacing: 14) {
                    Button(action: onBack) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(AppTheme.primaryBlue)
                            .frame(width: 40, height: 40)
                            .background(AppTheme.chipInactiveBg)
                            .clipShape(Circle())
                    }

                    Text(L10n.t("Settings", vi: "Cài Đặt", lang: lang))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)

                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // 1. Sound & Music
                        sectionHeader(L10n.t("Sound & Music", vi: "Âm thanh & Nhạc nền", lang: lang))
                        settingsCard {
                            VStack(spacing: 14) {
                                Toggle(isOn: $settings.isSfxEnabled) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L10n.t("Sound Effects (SFX)", vi: "Hiệu ứng âm thanh (SFX)", lang: lang))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(L10n.t("Ding, buzz, and crash sound cues", vi: "Âm báo đúng, sai và va chạm", lang: lang))
                                            .font(.system(size: 12))
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                }
                                .tint(AppTheme.primaryBlue)
                                .onChange(of: settings.isSfxEnabled) { _ in soundManager.updateVolumes() }

                                if settings.isSfxEnabled {
                                    Slider(value: $settings.sfxVolume, in: 0...1, step: 0.05)
                                        .tint(AppTheme.primaryBlue)
                                        .onChange(of: settings.sfxVolume) { _ in soundManager.updateVolumes() }
                                }

                                Divider()

                                Toggle(isOn: $settings.isBgmEnabled) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L10n.t("Background Music (BGM)", vi: "Nhạc nền trận đấu (BGM)", lang: lang))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(L10n.t("Upbeat background loop during challenges", vi: "Phát nhạc nền sôi động khi thử thách", lang: lang))
                                            .font(.system(size: 12))
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                }
                                .tint(AppTheme.primaryBlue)
                                .onChange(of: settings.isBgmEnabled) { _ in soundManager.updateVolumes() }

                                if settings.isBgmEnabled {
                                    Slider(value: $settings.bgmVolume, in: 0...1, step: 0.05)
                                        .tint(AppTheme.primaryBlue)
                                        .onChange(of: settings.bgmVolume) { _ in soundManager.updateVolumes() }
                                }
                            }
                        }

                        // 2. Language & Speech Engine
                        sectionHeader(L10n.t("Language & Speech Engine", vi: "Ngôn ngữ & Nhận diện giọng nói", lang: lang))
                        settingsCard {
                            VStack(spacing: 14) {
                                HStack {
                                    Text(L10n.t("App Language", vi: "Ngôn ngữ giao diện", lang: lang))
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(AppTheme.textPrimary)
                                    Spacer()
                                    Picker("", selection: $settings.language) {
                                        ForEach(AppLanguage.allCases) { item in
                                            Text(item.displayName).tag(item)
                                        }
                                    }
                                    .pickerStyle(MenuPickerStyle())
                                    .tint(AppTheme.primaryBlue)
                                }

                                Divider()

                                Toggle(isOn: $settings.preferOnDeviceSpeech) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L10n.t("On-Device Speech (Recommended)", vi: "Ưu tiên nhận diện trên máy (On-Device)", lang: lang))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(L10n.t("Zero-latency offline recognition via Speech.framework", vi: "Độ trễ gần bằng 0, hoạt động cả khi ngoại tuyến", lang: lang))
                                            .font(.system(size: 12))
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                }
                                .tint(AppTheme.primaryBlue)
                            }
                        }

                        // 3. Device Permissions
                        sectionHeader(L10n.t("Device Permissions", vi: "Quyền thiết bị", lang: lang))
                        settingsCard {
                            VStack(spacing: 12) {
                                permissionStatusRow(
                                    icon: "mic.fill",
                                    title: L10n.t("Microphone", vi: "Microphone", lang: lang),
                                    granted: permissionManager.isMicrophoneAuthorized,
                                    lang: lang
                                )
                                permissionStatusRow(
                                    icon: "waveform",
                                    title: L10n.t("Speech Recognition", vi: "Nhận diện giọng nói", lang: lang),
                                    granted: permissionManager.isSpeechAuthorized,
                                    lang: lang
                                )
                                permissionStatusRow(
                                    icon: "camera.fill",
                                    title: L10n.t("Front Camera", vi: "Camera trước", lang: lang),
                                    granted: permissionManager.isCameraAuthorized,
                                    lang: lang
                                )

                                Button(action: { permissionManager.openAppSettings() }) {
                                    HStack {
                                        Text(L10n.t("Manage permissions in iOS Settings", vi: "Quản lý quyền trong Cài đặt iOS", lang: lang))
                                            .font(.system(size: 13, weight: .semibold))
                                        Spacer()
                                        Image(systemName: "arrow.up.right.square")
                                    }
                                    .foregroundColor(AppTheme.primaryBlue)
                                    .padding(12)
                                    .background(Color(hex: 0xF1F5F9))
                                    .cornerRadius(10)
                                }
                            }
                        }

                        // 4. Remote Content Sync (Supabase)
                        sectionHeader(L10n.t("Vocabulary & Remote Config", vi: "Kho từ vựng & Đồng bộ từ xa", lang: lang))
                        settingsCard {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L10n.t("Active Library", vi: "Kho từ vựng hiện tại", lang: lang))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(vocabRepo.lastSyncDate != nil
                                             ? L10n.t("Last sync: \(formatDate(vocabRepo.lastSyncDate!))", vi: "Đồng bộ gần nhất: \(formatDate(vocabRepo.lastSyncDate!))", lang: lang)
                                             : L10n.t("Bundled offline seed (v\(vocabRepo.contentVersion))", vi: "Dữ liệu offline cục bộ (v\(vocabRepo.contentVersion))", lang: lang))
                                            .font(.system(size: 12))
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    Text("\(vocabRepo.allWords.count)")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(AppTheme.primaryBlue)
                                }

                                if let msg = syncStatusMessage {
                                    Text(msg)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.orange)
                                }

                                Button(action: triggerManualSync) {
                                    HStack {
                                        if vocabRepo.isSyncing {
                                            ProgressView().tint(.white)
                                        } else {
                                            Image(systemName: "arrow.triangle.2.circlepath")
                                        }
                                        Text(L10n.t("Sync Vocabulary (Supabase)", vi: "Đồng Bộ Từ Vựng (Supabase)", lang: lang))
                                    }
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(AppTheme.primaryBlue)
                                    .cornerRadius(12)
                                }
                                .disabled(vocabRepo.isSyncing)
                            }
                        }

                        // 5. Data Safety & About
                        sectionHeader(L10n.t("Data Safety & Privacy", vi: "An toàn dữ liệu & Quyền riêng tư", lang: lang))
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 22))
                                .foregroundColor(Color(hex: 0x16A34A))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(L10n.t("Your Privacy Is Protected", vi: "Dữ liệu của bạn được bảo vệ", lang: lang))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(Color(hex: 0x15803D))
                                Text(L10n.t("Voice audio is processed locally on-device whenever supported and is never sold or tracked. Recorded videos are only saved when you tap Save.", vi: "Giọng nói được xử lý trên thiết bị khi khả dụng và không bị theo dõi. Video chỉ lưu khi bạn bấm Lưu.", lang: lang))
                                    .font(.system(size: 12))
                                    .foregroundColor(Color(hex: 0x166534))
                            }
                        }
                        .padding(14)
                        .background(Color(hex: 0xF0FDF4))
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: 0x86EFAC), lineWidth: 1))

                        sectionHeader(L10n.t("About App", vi: "Thông tin ứng dụng", lang: lang))
                        settingsCard {
                            VStack(spacing: 12) {
                                HStack {
                                    Text(L10n.t("Version", vi: "Phiên bản", lang: lang))
                                        .foregroundColor(AppTheme.textSecondary)
                                    Spacer()
                                    Text("\(AppConfiguration.appVersion) (Build \(AppConfiguration.buildNumber))")
                                        .fontWeight(.bold)
                                        .foregroundColor(AppTheme.textPrimary)
                                }
                                Divider()
                                Button(action: { showCreditsDialog = true }) {
                                    HStack {
                                        Text(L10n.t("Credits & Pipeline Specs", vi: "Thông số & Công nghệ", lang: lang))
                                            .fontWeight(.semibold)
                                            .foregroundColor(AppTheme.primaryBlue)
                                        Spacer()
                                        Image(systemName: "info.circle")
                                            .foregroundColor(AppTheme.primaryBlue)
                                    }
                                }
                            }
                            .font(.system(size: 14))
                        }

                        Spacer(minLength: 32)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .onAppear {
            permissionManager.checkAllPermissions()
        }
        .alert(isPresented: $showCreditsDialog) {
            Alert(
                title: Text("Voice Filter: Speak Challenge"),
                message: Text("• Native SwiftUI + AVFoundation 9:16 AR Pipeline\n• Shared CoreGraphics Isometric 3D Renderer + AVVideoCompositing\n• Speech.framework On-Device Recognition\n• Double Metaphone, Soundex & Levenshtein Matcher"),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(AppTheme.textSecondary)
            .padding(.leading, 4)
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .background(AppTheme.surfaceWhite)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }

    private func permissionStatusRow(icon: String, title: String, granted: Bool, lang: AppLanguage) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(AppTheme.primaryBlue)
                .frame(width: 24)
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppTheme.textPrimary)
            Spacer()
            Text(granted ? L10n.t("Granted", vi: "Đã cấp", lang: lang) : L10n.t("Not granted", vi: "Chưa cấp", lang: lang))
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(granted ? Color(hex: 0x16A34A) : Color(hex: 0xDC2626))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(granted ? Color(hex: 0xDCFCE7) : Color(hex: 0xFEE2E2))
                .cornerRadius(8)
        }
    }

    private func triggerManualSync() {
        syncStatusMessage = nil
        vocabRepo.syncRemoteVocabulary { success, errMsg in
            syncStatusMessage = success
                ? L10n.t("Synced remote vocabulary successfully!", vi: "Đã đồng bộ từ vựng mới nhất!", lang: settings.language)
                : (errMsg ?? L10n.t("Sync unavailable offline.", vi: "Không thể đồng bộ ngoại tuyến.", lang: settings.language))
        }
    }

    private func formatDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm dd/MM/yyyy"
        return f.string(from: date)
    }
}
