import Foundation

public enum TimelineEventType: String, Codable {
    case gameStart = "GAME_START"
    case gateSpawn = "GATE_SPAWN"
    case gatePass = "GATE_PASS"
    case gateCrash = "GATE_CRASH"
    case wordTimeout = "WORD_TIMEOUT"
    case gameOver = "GAME_OVER"
}

public struct GameTimelineEvent: Identifiable, Codable, Equatable {
    public let id: UUID
    public let type: TimelineEventType
    public let timestampMs: Int64
    public let payload: String
    public let wordIndex: Int

    public init(
        id: UUID = UUID(),
        type: TimelineEventType,
        timestampMs: Int64,
        payload: String = "",
        wordIndex: Int = 0
    ) {
        self.id = id
        self.type = type
        self.timestampMs = timestampMs
        self.payload = payload
        self.wordIndex = wordIndex
    }
}

public final class GameEventTimeline {
    private var events: [GameTimelineEvent] = []

    public init() {}

    public func record(
        type: TimelineEventType,
        timestampMs: Int64,
        payload: String = "",
        wordIndex: Int = 0
    ) {
        events.append(GameTimelineEvent(type: type, timestampMs: timestampMs, payload: payload, wordIndex: wordIndex))
    }

    public func clear() {
        events.removeAll()
    }

    public var allEvents: [GameTimelineEvent] {
        events
    }
}

public enum FinishReason: String, Codable, Equatable {
    case completed = "COMPLETED"
    case livesDepleted = "LIVES_DEPLETED"
    case timeOut = "TIME_OUT"
    case userQuit = "USER_QUIT"
}

public struct GameResult: Codable, Equatable {
    public let finalScore: Int
    public let wordsCompleted: Int
    public let totalWords: Int
    public let accuracyPercent: Float
    public let maxCombo: Int
    public let reason: FinishReason
    public let stars: Int
    public let timeElapsedSeconds: Float

    public init(
        finalScore: Int,
        wordsCompleted: Int,
        totalWords: Int,
        accuracyPercent: Float,
        maxCombo: Int,
        reason: FinishReason,
        stars: Int,
        timeElapsedSeconds: Float
    ) {
        self.finalScore = finalScore
        self.wordsCompleted = wordsCompleted
        self.totalWords = totalWords
        self.accuracyPercent = accuracyPercent
        self.maxCombo = maxCombo
        self.reason = reason
        self.stars = stars
        self.timeElapsedSeconds = timeElapsedSeconds
    }
}

public struct PlayingState: Equatable {
    public var words: [WordItem]
    public var currentWordIndex: Int
    public var livesRemaining: Int
    public var maxLives: Int
    public var score: Int
    public var combo: Int
    public var maxCombo: Int
    public var elapsedSeconds: Float
    public var maxDurationSeconds: Int
    public var wordElapsedMs: Int64
    public var wordTimeLimitMs: Int64
    public var gateProgress: Float
    public var isGateSuccess: Bool?
    public var consecutiveCorrect: Int
    public var isGateTransitioning: Bool
    public var bannerMessage: String?

    public var currentWord: WordItem? {
        guard currentWordIndex >= 0 && currentWordIndex < words.count else { return nil }
        return words[currentWordIndex]
    }

    public var nextWord: WordItem? {
        let nextIdx = currentWordIndex + 1
        guard nextIdx < words.count else { return nil }
        return words[nextIdx]
    }

    public var wordTimerProgress: Float {
        guard wordTimeLimitMs > 0 else { return 0 }
        return min(max(Float(wordElapsedMs) / Float(wordTimeLimitMs), 0), 1)
    }
}

public enum GameState: Equatable {
    case idle
    case countdown(secondsRemaining: Int)
    case playing(state: PlayingState)
    case paused(state: PlayingState)
    case finished(result: GameResult)
}

public struct FeedVideoItem: Identifiable, Equatable {
    public let id: String
    public let subjectKey: String
    public let title: String
    public let learnersCount: Int
    public let level: DifficultyLevel
    public let durationText: String
    public let targetWord: String
    public let phonetic: String?
    public let wordId: String?
    public let gameMode: GameModeType

    public init(
        id: String,
        subjectKey: String,
        title: String,
        learnersCount: Int,
        level: DifficultyLevel,
        durationText: String,
        targetWord: String,
        phonetic: String? = nil,
        wordId: String? = nil,
        gameMode: GameModeType = .voiceRunner
    ) {
        self.id = id
        self.subjectKey = subjectKey
        self.title = title
        self.learnersCount = learnersCount
        self.level = level
        self.durationText = durationText
        self.targetWord = targetWord
        self.phonetic = phonetic
        self.wordId = wordId
        self.gameMode = gameMode
    }
}
