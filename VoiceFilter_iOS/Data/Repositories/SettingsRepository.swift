import Foundation
import Combine

public enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case vietnamese = "vi"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .english: return "English 🇺🇸"
        case .vietnamese: return "Tiếng Việt 🇻🇳"
        }
    }
}

public final class SettingsRepository: ObservableObject {
    public static let shared = SettingsRepository()

    @Published public var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: Keys.language) }
    }

    @Published public var isSfxEnabled: Bool {
        didSet { defaults.set(isSfxEnabled, forKey: Keys.sfxEnabled) }
    }

    @Published public var isBgmEnabled: Bool {
        didSet { defaults.set(isBgmEnabled, forKey: Keys.bgmEnabled) }
    }

    @Published public var sfxVolume: Float {
        didSet { defaults.set(sfxVolume, forKey: Keys.sfxVolume) }
    }

    @Published public var bgmVolume: Float {
        didSet { defaults.set(bgmVolume, forKey: Keys.bgmVolume) }
    }

    @Published public var preferOnDeviceSpeech: Bool {
        didSet { defaults.set(preferOnDeviceSpeech, forKey: Keys.preferOnDevice) }
    }

    @Published public var highScore: Int {
        didSet { defaults.set(highScore, forKey: Keys.highScore) }
    }

    @Published public var dailyStreak: Int {
        didSet { defaults.set(dailyStreak, forKey: Keys.dailyStreak) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let language = "app_language"
        static let sfxEnabled = "sfx_enabled"
        static let bgmEnabled = "bgm_enabled"
        static let sfxVolume = "sfx_volume"
        static let bgmVolume = "bgm_volume"
        static let preferOnDevice = "prefer_on_device_speech"
        static let highScore = "high_score"
        static let dailyStreak = "daily_streak"
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedLang = defaults.string(forKey: Keys.language) ?? "en"
        self.language = AppLanguage(rawValue: savedLang) ?? .english
        self.isSfxEnabled = defaults.object(forKey: Keys.sfxEnabled) != nil ? defaults.bool(forKey: Keys.sfxEnabled) : true
        self.isBgmEnabled = defaults.object(forKey: Keys.bgmEnabled) != nil ? defaults.bool(forKey: Keys.bgmEnabled) : true
        self.sfxVolume = defaults.object(forKey: Keys.sfxVolume) != nil ? defaults.float(forKey: Keys.sfxVolume) : 0.85
        self.bgmVolume = defaults.object(forKey: Keys.bgmVolume) != nil ? defaults.float(forKey: Keys.bgmVolume) : 0.25
        self.preferOnDeviceSpeech = defaults.object(forKey: Keys.preferOnDevice) != nil ? defaults.bool(forKey: Keys.preferOnDevice) : true
        self.highScore = defaults.integer(forKey: Keys.highScore)
        let streak = defaults.integer(forKey: Keys.dailyStreak)
        self.dailyStreak = streak > 0 ? streak : 1
    }

    public func updateHighScore(score: Int) {
        if score > highScore {
            highScore = score
        }
    }
}
