import Foundation
import Combine

public final class VideoRepository: ObservableObject, VideoRepositoryProtocol {
    public static let shared = VideoRepository()

    @Published public private(set) var savedVideos: [RecordedVideo] = []
    private let store: LocalVideoStore

    public init(store: LocalVideoStore = LocalVideoStore()) {
        self.store = store
        self.savedVideos = store.loadAll()
    }

    public func reload() {
        savedVideos = store.loadAll()
    }

    @discardableResult
    public func saveVideo(
        from sourceURL: URL,
        subject: Subject,
        difficulty: DifficultyLevel,
        gameMode: GameModeType,
        durationSeconds: Int,
        wordsCompleted: Int,
        score: Int,
        stars: Int
    ) throws -> RecordedVideo {
        let entry = try store.saveVideo(
            from: sourceURL,
            subject: subject,
            difficulty: difficulty,
            gameMode: gameMode,
            durationSeconds: durationSeconds,
            wordsCompleted: wordsCompleted,
            score: score,
            stars: stars
        )
        DispatchQueue.main.async {
            self.savedVideos = self.store.loadAll()
        }
        return entry
    }

    public func deleteVideo(id: String) {
        store.deleteVideo(id: id)
        DispatchQueue.main.async {
            self.savedVideos = self.store.loadAll()
        }
    }

    public func url(for video: RecordedVideo) -> URL {
        store.videoURL(for: video)
    }

    public func thumbnailURL(for video: RecordedVideo) -> URL? {
        store.thumbnailURL(for: video)
    }
}
