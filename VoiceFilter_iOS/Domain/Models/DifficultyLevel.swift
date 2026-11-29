import Foundation

public enum DifficultyLevel: String, CaseIterable, Codable, Identifiable, Hashable {
    case basic = "basic"
    case medium = "medium"
    case advanced = "advanced"

    public var id: String { rawValue }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self).lowercased()
        switch raw {
        case "basic", "beginner", "easy":
            self = .basic
        case "medium", "intermediate":
            self = .medium
        case "advanced", "expert", "hard":
            self = .advanced
        default:
            self = .basic
        }
    }

    public static func fromKey(_ key: String) -> DifficultyLevel {
        switch key.lowercased() {
        case "basic", "beginner", "easy": return .basic
        case "medium", "intermediate": return .medium
        case "advanced", "expert", "hard": return .advanced
        default: return .basic
        }
    }

    public var labelEn: String {
        switch self {
        case .basic: return "Beginner"
        case .medium: return "Intermediate"
        case .advanced: return "Expert"
        }
    }

    public var labelVi: String {
        switch self {
        case .basic: return "Cơ bản"
        case .medium: return "Trung bình"
        case .advanced: return "Nâng cao"
        }
    }

    public var shortButtonLabelEn: String {
        switch self {
        case .basic: return "Easy"
        case .medium: return "Medium"
        case .advanced: return "Hard"
        }
    }

    public var config: DifficultyConfig {
        DifficultyConfig.forLevel(self)
    }

    public var timePerWord: TimeInterval {
        TimeInterval(config.timeLimitPerWordMs) / 1000.0
    }

    public var timeLimitPerWordMs: Int64 {
        config.timeLimitPerWordMs
    }

    public var minimumLevenshteinThreshold: Double {
        config.phoneticMatchThreshold
    }

    public var requiresLevenshteinOnPhoneticMatch: Bool {
        self == .advanced
    }
}

/// Configuration for Beginner / Intermediate / Expert aligned with VoiceFilterAdr DifficultyConfig.
public struct DifficultyConfig: Equatable {
    public let level: DifficultyLevel
    public let timeLimitPerWordMs: Int64
    public let minWordLength: Int
    public let maxWordLength: Int
    public let phoneticMatchThreshold: Double
    public let gateSpeedMultiplier: Float

    public init(
        level: DifficultyLevel,
        timeLimitPerWordMs: Int64,
        minWordLength: Int,
        maxWordLength: Int,
        phoneticMatchThreshold: Double,
        gateSpeedMultiplier: Float
    ) {
        self.level = level
        self.timeLimitPerWordMs = timeLimitPerWordMs
        self.minWordLength = minWordLength
        self.maxWordLength = maxWordLength
        self.phoneticMatchThreshold = phoneticMatchThreshold
        self.gateSpeedMultiplier = gateSpeedMultiplier
    }

    public static func forLevel(_ level: DifficultyLevel) -> DifficultyConfig {
        switch level {
        case .basic:
            return DifficultyConfig(
                level: level,
                timeLimitPerWordMs: 3000,
                minWordLength: 1,
                maxWordLength: 6,
                phoneticMatchThreshold: 0.65,
                gateSpeedMultiplier: 1.0
            )
        case .medium:
            return DifficultyConfig(
                level: level,
                timeLimitPerWordMs: 2500,
                minWordLength: 4,
                maxWordLength: 8,
                phoneticMatchThreshold: 0.80,
                gateSpeedMultiplier: 1.25
            )
        case .advanced:
            return DifficultyConfig(
                level: level,
                timeLimitPerWordMs: 2000,
                minWordLength: 6,
                maxWordLength: 15,
                phoneticMatchThreshold: 0.90,
                gateSpeedMultiplier: 1.50
            )
        }
    }
}
