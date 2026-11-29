import Foundation

public protocol WordRepositoryProtocol {
    var allWords: [WordItem] { get }
    func getWords(for subject: Subject, difficulty: DifficultyLevel?, gameMode: GameModeType?) -> [WordItem]
    func getTongueTwisters(difficulty: DifficultyLevel?) -> [WordItem]
    func search(query: String) -> [WordItem]
}

public protocol VideoRepositoryProtocol {
    var savedVideos: [RecordedVideo] { get }
    func saveVideo(from sourceURL: URL, subject: Subject, difficulty: DifficultyLevel, gameMode: GameModeType, durationSeconds: Int, wordsCompleted: Int, score: Int, stars: Int) throws -> RecordedVideo
    func deleteVideo(id: String)
    func url(for video: RecordedVideo) -> URL
}

public protocol BookmarkRepositoryProtocol {
    var bookmarkedSubjectKeys: Set<String> { get }
    func toggleBookmark(subjectKey: String)
    func isBookmarked(subjectKey: String) -> Bool
}

public protocol PurchaseRepositoryProtocol {
    var isPremium: Bool { get }
    func purchasePremium(planId: String)
    func restorePurchases() -> Bool
}
