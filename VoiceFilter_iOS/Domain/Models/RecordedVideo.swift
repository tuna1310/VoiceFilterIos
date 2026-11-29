import Foundation

public struct RecordedVideo: Identifiable, Codable, Equatable {
    public let id: String
    public let subjectKey: String
    public let subjectTitle: String
    public let difficulty: String
    public let gameMode: String
    public let durationSeconds: Int
    public let fileName: String
    public let thumbnailFileName: String?
    public let wordsCompleted: Int
    public let score: Int
    public let stars: Int
    public let createdAt: Date

    public init(
        id: String = UUID().uuidString,
        subjectKey: String,
        subjectTitle: String,
        difficulty: String,
        gameMode: String = GameModeType.voiceRunner.rawValue,
        durationSeconds: Int,
        fileName: String,
        thumbnailFileName: String? = nil,
        wordsCompleted: Int,
        score: Int = 0,
        stars: Int = 1,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.subjectKey = subjectKey
        self.subjectTitle = subjectTitle
        self.difficulty = difficulty
        self.gameMode = gameMode
        self.durationSeconds = durationSeconds
        self.fileName = fileName
        self.thumbnailFileName = thumbnailFileName
        self.wordsCompleted = wordsCompleted
        self.score = score
        self.stars = stars
        self.createdAt = createdAt
    }
}
