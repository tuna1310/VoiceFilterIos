import SwiftUI

public struct DifficultySelectionDialog: View {
    @EnvironmentObject private var settings: SettingsRepository

    public let initialMode: GameModeType
    public let initialLevel: DifficultyLevel
    public let onDismiss: () -> Void
    public let onStart: (DifficultyLevel, GameModeType) -> Void

    @State private var selectedLevel: DifficultyLevel
    @State private var selectedMode: GameModeType

    public init(
        initialMode: GameModeType = .voiceRunner,
        initialLevel: DifficultyLevel = .basic,
        onDismiss: @escaping () -> Void,
        onStart: @escaping (DifficultyLevel, GameModeType) -> Void
    ) {
        self.initialMode = initialMode
        self.initialLevel = initialLevel
        self.onDismiss = onDismiss
        self.onStart = onStart
        _selectedLevel = State(initialValue: initialLevel)
        _selectedMode = State(initialValue: initialMode)
    }

    public var body: some View {
        let lang = settings.language

        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 16) {
                HStack {
                    Spacer()
                    Text(L10n.t("Select Mode & Difficulty", vi: "Chọn Chế Độ & Độ Khó", lang: lang))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                    Spacer()
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(AppTheme.textSecondary)
                            .padding(8)
                            .background(Color(hex: 0xF1F5F9))
                            .clipShape(Circle())
                    }
                }

                // 3 Game Modes
                VStack(spacing: 8) {
                    ForEach(GameModeType.allCases) { mode in
                        let isSelected = selectedMode == mode
                        Button(action: { selectedMode = mode }) {
                            HStack(spacing: 12) {
                                Text(mode.emoji)
                                    .font(.system(size: 22))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mode.localizedTitle(lang))
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary)
                                    Text(mode.localizedDescription(lang))
                                        .font(.system(size: 12))
                                        .foregroundColor(AppTheme.textSecondary)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(isSelected ? AppTheme.primaryBlue.opacity(0.08) : Color(hex: 0xF8FAFC))
                            .cornerRadius(14)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(isSelected ? AppTheme.primaryBlue : AppTheme.borderLight, lineWidth: isSelected ? 2 : 1)
                            )
                        }
                    }
                }

                // 3 Difficulty Chips
                HStack(spacing: 8) {
                    ForEach(DifficultyLevel.allCases) { level in
                        let isSelected = selectedLevel == level
                        Button(action: { selectedLevel = level }) {
                            Text(L10n.difficultyChip(level, lang: lang))
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(isSelected ? .white : level.badgeColor)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(isSelected ? level.badgeColor : level.badgeColor.opacity(0.12))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(isSelected ? level.badgeColor : level.badgeColor.opacity(0.35), lineWidth: isSelected ? 2 : 1)
                                )
                        }
                    }
                }

                // Primary CTA
                Button(action: {
                    onStart(selectedLevel, selectedMode)
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                        Text(L10n.t("Start Challenge", vi: "Bắt Đầu Thử Thách", lang: lang))
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(AppTheme.primaryBlue)
                    .cornerRadius(16)
                }
            }
            .padding(20)
            .background(AppTheme.surfaceWhite)
            .cornerRadius(24)
            .shadow(color: Color.black.opacity(0.18), radius: 24, x: 0, y: 12)
            .padding(.horizontal, 24)
        }
    }
}
