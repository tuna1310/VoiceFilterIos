import SwiftUI

public struct SubjectsView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var vocabRepo: VocabularyRepository

    public let onSelectSubject: (Subject, DifficultyLevel) -> Void
    public let onBack: () -> Void

    @State private var selectedLevel: DifficultyLevel = .basic
    @State private var searchQuery: String = ""

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    public init(
        onSelectSubject: @escaping (Subject, DifficultyLevel) -> Void,
        onBack: @escaping () -> Void
    ) {
        self.onSelectSubject = onSelectSubject
        self.onBack = onBack
    }

    public var body: some View {
        let lang = settings.language

        ZStack {
            AppTheme.backgroundLight.ignoresSafeArea()

            VStack(spacing: 14) {
                // Header
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                            .frame(width: 40, height: 40)
                    }

                    Spacer()

                    Text(L10n.t("Subjects", vi: "Chủ đề", lang: lang))
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AppTheme.primaryBlue)

                    Spacer()

                    Color.clear.frame(width: 40, height: 40)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // 3 Difficulty Tabs: Beginner | Intermediate | Expert
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        levelPill(.basic, activeBg: AppTheme.primaryBlue, inactiveBg: Color(hex: 0xE8F1FD), inactiveText: AppTheme.primaryBlue, lang: lang)
                        levelPill(.medium, activeBg: AppTheme.levelIntermediate, inactiveBg: AppTheme.tabIntermediateBg, inactiveText: AppTheme.tabIntermediateText, lang: lang)
                        levelPill(.advanced, activeBg: AppTheme.levelExpert, inactiveBg: AppTheme.tabExpertBg, inactiveText: AppTheme.tabExpertText, lang: lang)
                    }
                    .padding(.horizontal, 16)
                }

                // Search Bar across 600 words
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(AppTheme.textSecondary)
                    TextField(L10n.t("Search 600+ words & IPA...", vi: "Tìm kiếm 600+ từ vựng & IPA...", lang: lang), text: $searchQuery)
                        .foregroundColor(AppTheme.textPrimary)
                    if !searchQuery.isEmpty {
                        Button(action: { searchQuery = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }
                .padding(12)
                .background(AppTheme.surfaceWhite)
                .cornerRadius(14)
                .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
                .padding(.horizontal, 16)

                ScrollView(showsIndicators: false) {
                    if searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        LazyVGrid(columns: columns, spacing: 18) {
                            ForEach(Subject.allCases) { subj in
                                Button(action: { onSelectSubject(subj, selectedLevel) }) {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 24)
                                                .fill(subj.pastelBgColor)
                                                .aspectRatio(1.0, contentMode: .fit)

                                            VStack(spacing: 8) {
                                                Image(systemName: subj.sfSymbolName)
                                                    .font(.system(size: 46, weight: .bold))
                                                    .foregroundColor(subj.cardColor)
                                                Text(subj.emoji)
                                                    .font(.system(size: 24))
                                            }
                                        }

                                        Text(subj.localizedTitle(lang))
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(AppTheme.primaryBlue)
                                            .lineLimit(1)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 28)
                    } else {
                        let results = vocabRepo.search(query: searchQuery)
                        LazyVStack(spacing: 10) {
                            ForEach(results) { word in
                                Button(action: {
                                    onSelectSubject(Subject.fromKey(word.subject), word.level)
                                }) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(word.word)
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(AppTheme.textPrimary)
                                            if !word.phonetic.isEmpty {
                                                Text(word.phonetic)
                                                    .font(.system(size: 13, weight: .medium))
                                                    .foregroundColor(AppTheme.primaryBlue)
                                            }
                                            if !word.tip.isEmpty {
                                                Text(word.tip)
                                                    .font(.system(size: 12))
                                                    .foregroundColor(AppTheme.textSecondary)
                                                    .lineLimit(2)
                                            }
                                        }
                                        Spacer()
                                        Text(word.level.localizedLabel(lang))
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(word.level.badgeColor)
                                            .clipShape(Capsule())
                                    }
                                    .padding(14)
                                    .background(AppTheme.surfaceWhite)
                                    .cornerRadius(14)
                                    .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 28)
                    }
                }
            }
        }
    }

    private func levelPill(
        _ level: DifficultyLevel,
        activeBg: Color,
        inactiveBg: Color,
        inactiveText: Color,
        lang: AppLanguage
    ) -> some View {
        let isSelected = selectedLevel == level
        return Button(action: { selectedLevel = level }) {
            Text(level.localizedLabel(lang))
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(isSelected ? .white : inactiveText)
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .background(isSelected ? activeBg : inactiveBg)
                .clipShape(Capsule())
        }
    }
}
