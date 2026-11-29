import Foundation

public struct WordItem: Identifiable, Codable, Hashable {
    public let id: String
    public let word: String
    public let phonetic: String
    public let tip: String
    public let level: DifficultyLevel
    public let subject: String
    public let acceptedVariants: [String]
    public let banner: String?
    public let gameMode: GameModeType?

    enum CodingKeys: String, CodingKey {
        case id
        case word
        case sentence // supports Supabase tongue_twisters table mapping
        case phonetic
        case tip
        case level
        case subject
        case acceptedVariants = "accepted_variants"
        case banner
        case gameMode = "game_mode"
    }

    public init(
        id: String = UUID().uuidString,
        word: String,
        phonetic: String = "",
        tip: String = "",
        level: DifficultyLevel = .basic,
        subject: String = "colors",
        acceptedVariants: [String] = [],
        banner: String? = nil,
        gameMode: GameModeType? = .voiceRunner
    ) {
        self.id = id
        self.word = word
        self.phonetic = phonetic
        self.tip = tip
        self.level = level
        self.subject = subject
        self.acceptedVariants = acceptedVariants
        self.banner = banner
        self.gameMode = gameMode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        if let w = try container.decodeIfPresent(String.self, forKey: .word), !w.isEmpty {
            self.word = w
        } else {
            self.word = try container.decodeIfPresent(String.self, forKey: .sentence) ?? ""
        }
        self.phonetic = try container.decodeIfPresent(String.self, forKey: .phonetic) ?? ""
        self.tip = try container.decodeIfPresent(String.self, forKey: .tip) ?? ""
        self.level = try container.decodeIfPresent(DifficultyLevel.self, forKey: .level) ?? .basic
        self.subject = try container.decodeIfPresent(String.self, forKey: .subject) ?? "tongue_twister"
        self.acceptedVariants = try container.decodeIfPresent([String].self, forKey: .acceptedVariants) ?? []
        self.banner = try container.decodeIfPresent(String.self, forKey: .banner)

        if let modeStr = try container.decodeIfPresent(String.self, forKey: .gameMode) {
            self.gameMode = GameModeType(rawValue: modeStr)
        } else {
            self.gameMode = self.subject == "tongue_twister" ? .tongueTwister : .voiceRunner
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(word, forKey: .word)
        try container.encode(phonetic, forKey: .phonetic)
        try container.encode(tip, forKey: .tip)
        try container.encode(level, forKey: .level)
        try container.encode(subject, forKey: .subject)
        try container.encode(acceptedVariants, forKey: .acceptedVariants)
        try container.encodeIfPresent(banner, forKey: .banner)
        try container.encodeIfPresent(gameMode?.rawValue, forKey: .gameMode)
    }
}
