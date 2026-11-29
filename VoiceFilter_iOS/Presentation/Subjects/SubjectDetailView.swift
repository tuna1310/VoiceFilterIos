import SwiftUI

public struct SubjectDetailView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var vocabRepo: VocabularyRepository
    @EnvironmentObject private var bookmarkRepo: BookmarkRepository

    public let subject: Subject
    public let initialDifficulty: DifficultyLevel
    public let onStartChallenge: (Subject, DifficultyLevel, GameModeType) -> Void
    public let onBack: () -> Void

    @State private var showDifficultyDialog = false

    public init(
        subject: Subject,
        initialDifficulty: DifficultyLevel = .basic,
        onStartChallenge: @escaping (Subject, DifficultyLevel, GameModeType) -> Void,
        onBack: @escaping () -> Void
    ) {
        self.subject = subject
        self.initialDifficulty = initialDifficulty
        self.onStartChallenge = onStartChallenge
        self.onBack = onBack
    }

    public var body: some View {
        let lang = settings.language
        let isBookmarked = bookmarkRepo.isBookmarked(subjectKey: subject.key)
        let sampleWord = vocabRepo.getWords(for: subject, difficulty: initialDifficulty, gameMode: .voiceRunner).first

        ZStack {
            AppTheme.backgroundLight.ignoresSafeArea()

            VStack(spacing: 14) {
                // Top Bar
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                            .frame(width: 40, height: 40)
                    }

                    Spacer()

                    VStack(spacing: 2) {
                        Text(subject.localizedTitle(lang))
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(AppTheme.primaryBlue)
                        Text(L10n.learners(subject.learnersCount, lang: lang))
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Spacer()

                    Button(action: { bookmarkRepo.toggleBookmark(subjectKey: subject.key) }) {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 22))
                            .foregroundColor(AppTheme.primaryBlue)
                            .frame(width: 40, height: 40)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Large 3D Isometric Gate Preview Card
                ZStack {
                    IsometricGatePreviewCard(
                        word: sampleWord?.word ?? subject.titleEn,
                        phonetic: sampleWord?.phonetic,
                        accentUIColor: subject.cardUIColor,
                        isLarge: true
                    )

                    VStack {
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "mic.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppTheme.neonGreen)
                                Text("Voice Filter Challenge")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.55))
                            .cornerRadius(14)

                            Spacer()

                            Text("\(subject.emoji) \(subject.localizedTitle(lang))")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(0.55))
                                .cornerRadius(14)
                        }
                        Spacer()
                    }
                    .padding(16)
                }
                .cornerRadius(24)
                .shadow(color: Color.black.opacity(0.14), radius: 12, x: 0, y: 6)
                .padding(.horizontal, 16)

                // Primary CTA
                Button(action: { showDifficultyDialog = true }) {
                    Text(L10n.t("Try This Subject", vi: "Thử Chủ Đề Này", lang: lang))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(AppTheme.primaryBlue)
                        .cornerRadius(28)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }

            if showDifficultyDialog {
                DifficultySelectionDialog(
                    initialMode: subject.defaultGameMode,
                    initialLevel: initialDifficulty,
                    onDismiss: { showDifficultyDialog = false },
                    onStart: { level, mode in
                        showDifficultyDialog = false
                        onStartChallenge(subject, level, mode)
                    }
                )
            }
        }
    }
}
