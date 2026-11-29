import SwiftUI
import AVKit

public struct ResultView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var videoRepo: VideoRepository

    public let result: GameResult
    public let subject: Subject
    public let difficulty: DifficultyLevel
    public let gameMode: GameModeType
    public let videoURL: URL
    public let onPlayAgain: () -> Void
    public let onGoHome: () -> Void

    @State private var player: AVPlayer?
    @State private var loopObserver: NSObjectProtocol?
    @State private var isSaving = false
    @State private var isSaved = false
    @State private var saveMessage: String?
    @State private var showShareSheet = false
    @State private var shareAlertMessage: String? = nil

    private let shareManager = SocialShareManager.shared

    public init(
        result: GameResult,
        subject: Subject,
        difficulty: DifficultyLevel,
        gameMode: GameModeType,
        videoURL: URL,
        onPlayAgain: @escaping () -> Void,
        onGoHome: @escaping () -> Void
    ) {
        self.result = result
        self.subject = subject
        self.difficulty = difficulty
        self.gameMode = gameMode
        self.videoURL = videoURL
        self.onPlayAgain = onPlayAgain
        self.onGoHome = onGoHome
    }

    public var body: some View {
        let lang = settings.language

        ZStack {
            AppTheme.backgroundLight.ignoresSafeArea()

            if result.stars >= 2 {
                ConfettiView().ignoresSafeArea()
            }

            VStack(spacing: 14) {
                // Top Bar
                HStack {
                    Button(action: onGoHome) {
                        Image(systemName: "house.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(AppTheme.primaryBlue)
                            .frame(width: 40, height: 40)
                            .background(AppTheme.chipInactiveBg)
                            .clipShape(Circle())
                    }

                    Spacer()

                    Text(L10n.t("Challenge Complete!", vi: "Hoàn Thành Thử Thách!", lang: lang))
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)

                    Spacer()

                    Button(action: onPlayAgain) {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(AppTheme.textSecondary)
                            .frame(width: 40, height: 40)
                            .background(AppTheme.chipInactiveBg)
                            .clipShape(Circle())
                    }
                }

                // 1-3 Stars
                HStack(spacing: 8) {
                    ForEach(1...3, id: \.self) { idx in
                        Image(systemName: idx <= result.stars ? "star.fill" : "star")
                            .font(.system(size: 32))
                            .foregroundColor(idx <= result.stars ? Color(hex: 0xFFB300) : Color(hex: 0xCBD5E1))
                    }
                }

                // 3 Stat Cards
                HStack(spacing: 10) {
                    statCard(title: L10n.t("Score", vi: "Điểm", lang: lang), value: "\(result.finalScore)", color: AppTheme.primaryBlue)
                    statCard(title: L10n.t("Words", vi: "Từ", lang: lang), value: "\(result.wordsCompleted)", color: AppTheme.successGreen)
                    statCard(title: L10n.t("Max Combo", vi: "Combo", lang: lang), value: "\(result.maxCombo)x", color: Color(hex: 0xF59E0B))
                }

                // Video Preview Card
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(hex: 0x0F172A))

                    if let player = player {
                        VideoPlayer(player: player)
                            .cornerRadius(24)
                    }

                    VStack {
                        HStack {
                            Text("\(subject.localizedTitle(lang)) • \(difficulty.localizedLabel(lang))")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(difficulty.badgeColor)
                                .clipShape(Capsule())

                            Spacer()

                            HStack(spacing: 4) {
                                Image(systemName: "waveform")
                                    .font(.system(size: 11))
                                    .foregroundColor(AppTheme.neonGreen)
                                Text("Voice Filter")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.55))
                            .cornerRadius(12)
                        }
                        Spacer()
                    }
                    .padding(14)
                }
                .frame(maxHeight: .infinity)

                if let msg = saveMessage {
                    Text(msg)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppTheme.successGreen)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(AppTheme.successGreen.opacity(0.12))
                        .clipShape(Capsule())
                }

                // 1-Tap Social Share Strip
                HStack(spacing: 10) {
                    socialButton(title: "TikTok", color: Color(hex: 0x111827)) {
                        shareManager.shareToTikTok(videoURL: videoURL) { ok, err in
                            if !ok { shareAlertMessage = err ?? "Unable to open TikTok." }
                        }
                    }
                    socialButton(title: "IG Story", color: Color(hex: 0xE1306C)) {
                        shareManager.shareToInstagramStories(videoURL: videoURL) { ok, err in
                            if !ok { shareAlertMessage = err ?? "Unable to open Instagram." }
                        }
                    }
                    socialButton(title: "Facebook", color: Color(hex: 0x1877F2)) {
                        shareManager.shareToFacebookStories(videoURL: videoURL) { ok, err in
                            if !ok { shareAlertMessage = err ?? "Unable to open Facebook." }
                        }
                    }
                }

                // Primary Action Row: Retry | Save Video | Share Sheet
                HStack(spacing: 12) {
                    Button(action: onPlayAgain) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                            Text(L10n.t("Retry", vi: "Thử Lại", lang: lang))
                        }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(AppTheme.primaryBlue)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppTheme.surfaceWhite)
                        .cornerRadius(26)
                        .overlay(RoundedRectangle(cornerRadius: 26).stroke(AppTheme.primaryBlue, lineWidth: 1.5))
                    }

                    Button(action: saveVideo) {
                        HStack(spacing: 6) {
                            if isSaving {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: isSaved ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                            }
                            Text(isSaved ? L10n.t("Saved", vi: "Đã Lưu", lang: lang) : L10n.t("Save Video", vi: "Lưu Video", lang: lang))
                        }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(isSaved ? AppTheme.successGreen : AppTheme.primaryBlue)
                        .cornerRadius(26)
                    }
                    .disabled(isSaving)

                    Button(action: { showShareSheet = true }) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(AppTheme.primaryBlue)
                            .frame(width: 52, height: 52)
                            .background(AppTheme.chipInactiveBg)
                            .clipShape(Circle())
                    }
                }
            }
            .padding(20)
        }
        .onAppear {
            let item = AVPlayerItem(url: videoURL)
            let p = AVPlayer(playerItem: item)
            player = p
            loopObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { _ in
                p.seek(to: .zero)
                p.play()
            }
            p.play()
        }
        .onDisappear {
            if let obs = loopObserver { NotificationCenter.default.removeObserver(obs) }
            player?.pause()
            player = nil
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(activityItems: [videoURL])
        }
        .alert(isPresented: Binding(get: { shareAlertMessage != nil }, set: { if !$0 { shareAlertMessage = nil } })) {
            Alert(
                title: Text("Share"),
                message: Text(shareAlertMessage ?? ""),
                primaryButton: .default(Text("Share Sheet")) { showShareSheet = true },
                secondaryButton: .cancel()
            )
        }
    }

    private func statCard(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(AppTheme.textSecondary)
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppTheme.surfaceWhite)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    private func socialButton(title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(color)
                .cornerRadius(14)
        }
    }

    private func saveVideo() {
        isSaving = true
        _ = try? videoRepo.saveVideo(
            from: videoURL,
            subject: subject,
            difficulty: difficulty,
            gameMode: gameMode,
            durationSeconds: max(Int(result.timeElapsedSeconds), 1),
            wordsCompleted: result.wordsCompleted,
            score: result.finalScore,
            stars: result.stars
        )

        PhotoLibraryExporter.shared.saveVideoToAlbum(fileURL: videoURL) { exportResult in
            isSaving = false
            isSaved = true
            switch exportResult {
            case .success:
                saveMessage = L10n.t("Saved to Photos & My Videos!", vi: "Đã lưu vào Thư viện ảnh & Video của tôi!", lang: settings.language)
            case .failure:
                saveMessage = L10n.t("Saved to My Videos!", vi: "Đã lưu vào Video của tôi!", lang: settings.language)
            }
        }
    }
}

public struct ShareSheet: UIViewControllerRepresentable {
    public let activityItems: [Any]

    public func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    public func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
