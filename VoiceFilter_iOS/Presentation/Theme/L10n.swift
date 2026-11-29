import Foundation

public enum L10n {
    public static func t(_ en: String, vi: String, lang: AppLanguage = SettingsRepository.shared.language) -> String {
        lang == .vietnamese ? vi : en
    }

    public static func learners(_ count: Int, lang: AppLanguage) -> String {
        lang == .vietnamese ? "\(count) Người học" : "\(count) Learners"
    }

    public static func difficultyChip(_ level: DifficultyLevel, lang: AppLanguage) -> String {
        switch (level, lang) {
        case (.basic, .english): return "Beginner (3.0s)"
        case (.medium, .english): return "Intermediate (2.5s)"
        case (.advanced, .english): return "Expert (2.0s)"
        case (.basic, .vietnamese): return "Cơ bản (3.0s)"
        case (.medium, .vietnamese): return "Trung bình (2.5s)"
        case (.advanced, .vietnamese): return "Nâng cao (2.0s)"
        }
    }
}
