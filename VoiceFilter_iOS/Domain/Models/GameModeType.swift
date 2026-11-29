import Foundation

public enum GameModeType: String, CaseIterable, Codable, Identifiable, Hashable {
    case voiceRunner = "voice_runner"
    case tongueTwister = "tongue_twister"
    case categoryRush = "category_rush"

    public var id: String { rawValue }

    public static func fromKey(_ key: String) -> GameModeType {
        switch key.lowercased() {
        case "tongue_twister", "tonguetwister": return .tongueTwister
        case "category_rush", "categoryrush": return .categoryRush
        default: return .voiceRunner
        }
    }

    public var titleEn: String {
        switch self {
        case .voiceRunner: return "Voice Runner"
        case .tongueTwister: return "Tongue Twister"
        case .categoryRush: return "Category Rush"
        }
    }

    public var titleVi: String {
        switch self {
        case .voiceRunner: return "Voice Runner"
        case .tongueTwister: return "Thử Thách Líu Lưỡi"
        case .categoryRush: return "Đua Từ 30s"
        }
    }

    public var descriptionEn: String {
        switch self {
        case .voiceRunner: return "Clear 3D word gates with 3 lives"
        case .tongueTwister: return "Speak tricky tongue twisters fluently"
        case .categoryRush: return "30s rapid-fire topic words, no repeats"
        }
    }

    public var descriptionVi: String {
        switch self {
        case .voiceRunner: return "Đọc to để mở cổng gỗ 3D, giữ 3 tim sống sót"
        case .tongueTwister: return "Đọc trôi chảy câu líu lưỡi, không ngắt > 1.5s"
        case .categoryRush: return "Đọc nhanh tối đa từ theo chủ đề trong 30 giây"
        }
    }

    public var emoji: String {
        switch self {
        case .voiceRunner: return "🏃‍♂️"
        case .tongueTwister: return "👅"
        case .categoryRush: return "⚡"
        }
    }

    public var defaultDurationSeconds: Int {
        switch self {
        case .voiceRunner: return 60
        case .tongueTwister: return 60
        case .categoryRush: return 30
        }
    }

    public func effectiveDuration(selectedSeconds: Int) -> Int {
        switch self {
        case .voiceRunner: return selectedSeconds
        case .tongueTwister: return max(selectedSeconds, 30)
        case .categoryRush: return 30
        }
    }

    public func timeLimitPerWordMs(for level: DifficultyLevel) -> Int64 {
        switch self {
        case .voiceRunner: return level.timeLimitPerWordMs
        case .tongueTwister: return 60_000
        case .categoryRush: return 30_000
        }
    }
}
