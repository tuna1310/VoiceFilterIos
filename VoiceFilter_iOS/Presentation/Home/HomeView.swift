import SwiftUI

public struct HomeView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var bookmarkRepo: BookmarkRepository
    @EnvironmentObject private var purchaseRepo: PurchaseRepository
    @StateObject private var viewModel = HomeViewModel()

    public let onStartChallenge: (Subject, DifficultyLevel, GameModeType, String?) -> Void
    public let onOpenSubjects: () -> Void
    public let onOpenSettings: () -> Void
    public let onOpenPremium: () -> Void
    public let onSwitchToProfile: () -> Void

    private let gridColumns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    public init(
        onStartChallenge: @escaping (Subject, DifficultyLevel, GameModeType, String?) -> Void,
        onOpenSubjects: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onOpenPremium: @escaping () -> Void,
        onSwitchToProfile: @escaping () -> Void
    ) {
        self.onStartChallenge = onStartChallenge
        self.onOpenSubjects = onOpenSubjects
        self.onOpenSettings = onOpenSettings
        self.onOpenPremium = onOpenPremium
        self.onSwitchToProfile = onSwitchToProfile
    }

    public var body: some View {
        let lang = settings.language
        let currentSubject = viewModel.selectedSubject
        let feedItems = viewModel.feedItems(for: currentSubject)

        ZStack(alignment: .bottom) {
            AppTheme.backgroundLight.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // 1. Top Bar: "Voice Filter" + Subjects + Settings + "Get Premium"
                    HStack {
                        Text("Voice Filter")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(AppTheme.primaryBlue)

                        Spacer()

                        Button(action: onOpenSubjects) {
                            Image(systemName: "square.grid.2x2.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(AppTheme.primaryBlue)
                                .frame(width: 36, height: 36)
                                .background(AppTheme.chipInactiveBg)
                                .clipShape(Circle())
                        }

                        Button(action: onOpenSettings) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(AppTheme.primaryBlue)
                                .frame(width: 36, height: 36)
                                .background(AppTheme.chipInactiveBg)
                                .clipShape(Circle())
                        }

                        Button(action: onOpenPremium) {
                            Text(purchaseRepo.isPremium ? "PRO" : L10n.t("Get Premium", vi: "Mở Premium", lang: lang))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(AppTheme.primaryBlue)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    // 2. Hero Banner ("Unlock all features")
                    Button(action: onOpenPremium) {
                        HStack {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(L10n.t("Unlock\nall features", vi: "Mở khóa\nmọi tính năng", lang: lang))
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.leading)

                                Text(L10n.t("Get Premium", vi: "Mở Premium", lang: lang))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(AppTheme.primaryBlue)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                    .background(Color.white)
                                    .clipShape(Capsule())
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 8) {
                                Text("WORCESTERSHIRE")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(AppTheme.primaryBlue)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.white)
                                    .cornerRadius(10)

                                Text("ONOMATOPOEIA")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(AppTheme.primaryBlue)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.white)
                                    .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .frame(maxWidth: .infinity)
                        .frame(height: 130)
                        .background(
                            LinearGradient(
                                colors: [AppTheme.primaryBlue, AppTheme.heroGradientEnd],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(20)
                    }
                    .padding(.horizontal, 16)

                    // 3. Horizontal Category Chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Subject.allCases) { subj in
                                let isSelected = subj == currentSubject
                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        viewModel.selectedSubject = subj
                                    }
                                }) {
                                    Text(subj.localizedTitle(lang))
                                        .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                                        .foregroundColor(isSelected ? .white : AppTheme.chipInactiveText)
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 9)
                                        .background(isSelected ? AppTheme.primaryBlue : AppTheme.chipInactiveBg)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // 4. 2-Column Isometric Video Feed Grid
                    LazyVGrid(columns: gridColumns, spacing: 16) {
                        ForEach(feedItems) { item in
                            let isBookmarked = bookmarkRepo.isBookmarked(subjectKey: item.subjectKey)
                            FeedCardView(
                                item: item,
                                accentUIColor: currentSubject.cardUIColor,
                                isBookmarked: isBookmarked,
                                lang: lang,
                                onTapCard: {
                                    onStartChallenge(currentSubject, item.level, item.gameMode, item.wordId)
                                },
                                onToggleBookmark: {
                                    bookmarkRepo.toggleBookmark(subjectKey: item.subjectKey)
                                }
                            )
                        }

                        // "Add New Video" Card
                        Button(action: {
                            viewModel.subjectForModeDialog = currentSubject
                        }) {
                            VStack(spacing: 0) {
                                ZStack {
                                    LinearGradient(
                                        colors: [currentSubject.cardColor.opacity(0.55), AppTheme.primaryBlue],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )

                                    VStack {
                                        HStack {
                                            Text(DifficultyLevel.advanced.localizedLabel(lang))
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 4)
                                                .background(AppTheme.levelExpert)
                                                .clipShape(Capsule())
                                            Spacer()
                                        }
                                        Spacer()
                                    }
                                    .padding(10)

                                    Image(systemName: "plus")
                                        .font(.system(size: 30, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(width: 56, height: 56)
                                        .background(Color.white.opacity(0.32))
                                        .clipShape(Circle())
                                }
                                .aspectRatio(0.88, contentMode: .fit)

                                Text(L10n.t("Add New Video", vi: "Quay Video Mới", lang: lang))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(AppTheme.primaryBlue)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(AppTheme.surfaceWhite)
                            }
                            .cornerRadius(18)
                            .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }

            FloatingBottomNavBar(
                currentTab: .home,
                onSelectTab: { tab in
                    if tab == .profile {
                        onSwitchToProfile()
                    }
                },
                onCameraTap: {
                    viewModel.subjectForModeDialog = currentSubject
                }
            )

            if let dialogSubject = viewModel.subjectForModeDialog {
                DifficultySelectionDialog(
                    initialMode: dialogSubject.defaultGameMode,
                    onDismiss: { viewModel.subjectForModeDialog = nil },
                    onStart: { level, mode in
                        viewModel.subjectForModeDialog = nil
                        onStartChallenge(dialogSubject, level, mode, nil)
                    }
                )
            }
        }
    }
}

private struct FeedCardView: View {
    let item: FeedVideoItem
    let accentUIColor: UIColor
    let isBookmarked: Bool
    let lang: AppLanguage
    let onTapCard: () -> Void
    let onToggleBookmark: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onTapCard) {
                ZStack {
                    IsometricGatePreviewCard(
                        word: item.targetWord,
                        phonetic: item.phonetic,
                        accentUIColor: accentUIColor,
                        isLarge: false
                    )

                    VStack {
                        HStack {
                            Text(item.level.localizedLabel(lang))
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(item.level.badgeColor)
                                .clipShape(Capsule())

                            Spacer()

                            HStack(spacing: 4) {
                                Image(systemName: "mic.fill")
                                    .font(.system(size: 10))
                                Text(item.durationText)
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.45))
                            .cornerRadius(12)
                        }
                        Spacer()
                    }
                    .padding(10)
                }
                .aspectRatio(0.88, contentMode: .fit)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(AppTheme.primaryBlue)
                        .lineLimit(1)

                    Text(L10n.learners(item.learnersCount, lang: lang))
                        .font(.system(size: 12))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Button(action: onToggleBookmark) {
                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 18))
                        .foregroundColor(AppTheme.primaryBlue)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AppTheme.surfaceWhite)
        }
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
    }
}
