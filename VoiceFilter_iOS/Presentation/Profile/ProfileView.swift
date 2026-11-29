import SwiftUI
import AVKit

public struct ProfileView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var videoRepo: VideoRepository
    @EnvironmentObject private var bookmarkRepo: BookmarkRepository

    public let onSwitchToHome: () -> Void
    public let onOpenCamera: () -> Void
    public let onOpenSubject: (Subject) -> Void

    @State private var selectedTab: Int = 0
    @State private var activeVideoForPlayback: RecordedVideo? = nil

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    public init(
        onSwitchToHome: @escaping () -> Void,
        onOpenCamera: @escaping () -> Void,
        onOpenSubject: @escaping (Subject) -> Void
    ) {
        self.onSwitchToHome = onSwitchToHome
        self.onOpenCamera = onOpenCamera
        self.onOpenSubject = onOpenSubject
    }

    public var body: some View {
        let lang = settings.language
        let bookmarkedSubjects = Subject.allCases.filter { bookmarkRepo.isBookmarked(subjectKey: $0.key) }

        ZStack(alignment: .bottom) {
            AppTheme.backgroundLight.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                Text(L10n.t("Profile", vi: "Hồ Sơ", lang: lang))
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(AppTheme.primaryBlue)
                    .padding(.top, 10)

                // 2 Pill Tabs: My Videos | Bookmarks
                HStack(spacing: 12) {
                    pillTab(title: L10n.t("My Videos", vi: "Video của tôi", lang: lang), isSelected: selectedTab == 0) {
                        selectedTab = 0
                    }
                    pillTab(title: L10n.t("Bookmarks", vi: "Đã lưu", lang: lang), isSelected: selectedTab == 1) {
                        selectedTab = 1
                    }
                }

                if selectedTab == 0 {
                    if videoRepo.savedVideos.isEmpty {
                        emptyState(
                            icon: "video.fill",
                            title: L10n.t("No recorded videos yet", vi: "Chưa có video nào", lang: lang),
                            subtitle: L10n.t("Try a challenge and your saved videos will appear here!", vi: "Hãy thử thách phát âm và lưu video của bạn tại đây!", lang: lang)
                        )
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVGrid(columns: columns, spacing: 14) {
                                ForEach(videoRepo.savedVideos) { video in
                                    SavedVideoCard(
                                        video: video,
                                        thumbnailURL: videoRepo.thumbnailURL(for: video),
                                        videoURL: videoRepo.url(for: video),
                                        onPlay: { activeVideoForPlayback = video },
                                        onDelete: { videoRepo.deleteVideo(id: video.id) }
                                    )
                                }
                            }
                            .padding(.bottom, 100)
                        }
                    }
                } else {
                    if bookmarkedSubjects.isEmpty {
                        emptyState(
                            icon: "bookmark.fill",
                            title: L10n.t("No bookmarks yet", vi: "Chưa có chủ đề đã lưu", lang: lang),
                            subtitle: L10n.t("Bookmark your favorite subjects on Home or Subjects page!", vi: "Bấm biểu tượng đánh dấu ở Trang chủ hoặc Chủ đề để lưu nhanh!", lang: lang)
                        )
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVGrid(columns: columns, spacing: 14) {
                                ForEach(bookmarkedSubjects) { subj in
                                    Button(action: { onOpenSubject(subj) }) {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(subj.emoji)
                                                .font(.system(size: 28))
                                            Text(subj.localizedTitle(lang))
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(AppTheme.primaryBlue)
                                                .lineLimit(1)
                                            Text(L10n.learners(subj.learnersCount, lang: lang))
                                                .font(.system(size: 12))
                                                .foregroundColor(AppTheme.textSecondary)
                                            Spacer(minLength: 6)
                                            Text(L10n.t("Tap to practice →", vi: "Chạm để luyện tập →", lang: lang))
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(subj.cardColor)
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(AppTheme.surfaceWhite)
                                        .cornerRadius(18)
                                        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
                                    }
                                }
                            }
                            .padding(.bottom, 100)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)

            FloatingBottomNavBar(
                currentTab: .profile,
                onSelectTab: { tab in
                    if tab == .home { onSwitchToHome() }
                },
                onCameraTap: onOpenCamera
            )
        }
        .sheet(item: $activeVideoForPlayback) { video in
            SavedVideoPlayerSheet(videoURL: videoRepo.url(for: video), title: video.subjectTitle)
        }
    }

    private func pillTab(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(isSelected ? .white : AppTheme.chipInactiveText)
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .background(isSelected ? AppTheme.primaryBlue : AppTheme.chipInactiveBg)
                .clipShape(Capsule())
        }
    }

    private func emptyState(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 36))
                .foregroundColor(AppTheme.primaryBlue)
                .frame(width: 80, height: 80)
                .background(AppTheme.chipInactiveBg)
                .clipShape(Circle())
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(AppTheme.textPrimary)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

private struct SavedVideoCard: View {
    let video: RecordedVideo
    let thumbnailURL: URL?
    let videoURL: URL
    let onPlay: () -> Void
    let onDelete: () -> Void

    @State private var showShareSheet = false

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onPlay) {
                ZStack {
                    if let thumbURL = thumbnailURL, let uiImg = UIImage(contentsOfFile: thumbURL.path) {
                        Image(uiImage: uiImg)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Color(hex: 0x202A37)
                    }

                    Circle()
                        .fill(Color.black.opacity(0.45))
                        .frame(width: 48, height: 48)
                    Image(systemName: "play.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.white)
                }
                .aspectRatio(0.9, contentMode: .fit)
                .clipped()
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(video.subjectTitle)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(AppTheme.primaryBlue)
                        .lineLimit(1)
                    Text("\(video.durationSeconds)s • \(video.difficulty)")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Button(action: { showShareSheet = true }) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppTheme.primaryBlue)
                }

                Button(action: onDelete) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 15))
                        .foregroundColor(AppTheme.levelExpert)
                }
            }
            .padding(10)
            .background(AppTheme.surfaceWhite)
        }
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(activityItems: [videoURL])
        }
    }
}

private struct SavedVideoPlayerSheet: View {
    let videoURL: URL
    let title: String
    @State private var player: AVPlayer?

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                if let player = player {
                    VideoPlayer(player: player)
                        .ignoresSafeArea()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            let p = AVPlayer(url: videoURL)
            player = p
            p.play()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}
