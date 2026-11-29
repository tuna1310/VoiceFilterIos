import Foundation
import AVFoundation
import UIKit

public final class LocalVideoStore {
    public let baseDirectory: URL
    private let indexURL: URL

    public init(baseDirectory: URL? = nil) {
        let root = baseDirectory ?? {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            return docs.appendingPathComponent("VoiceFilter_Videos", isDirectory: true)
        }()
        self.baseDirectory = root
        self.indexURL = root.appendingPathComponent("videos_index.json")
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    public func loadAll() -> [RecordedVideo] {
        guard FileManager.default.fileExists(atPath: indexURL.path),
              let data = try? Data(contentsOf: indexURL),
              let items = try? JSONDecoder().decode([RecordedVideo].self, from: data) else {
            return []
        }
        return items.filter { FileManager.default.fileExists(atPath: videoURL(for: $0).path) }
            .sorted { $0.createdAt > $1.createdAt }
    }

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
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)

        let id = UUID().uuidString
        let fileName = "vf_\(id).mp4"
        let destURL = baseDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: destURL)
        try FileManager.default.copyItem(at: sourceURL, to: destURL)

        let thumbName = generateThumbnail(for: destURL, videoId: id)
        let entry = RecordedVideo(
            id: id,
            subjectKey: subject.key,
            subjectTitle: subject.titleEn,
            difficulty: difficulty.labelEn,
            gameMode: gameMode.rawValue,
            durationSeconds: max(durationSeconds, 1),
            fileName: fileName,
            thumbnailFileName: thumbName,
            wordsCompleted: wordsCompleted,
            score: score,
            stars: stars,
            createdAt: Date()
        )

        var existing = loadAll()
        existing.insert(entry, at: 0)
        persistIndex(existing)
        return entry
    }

    public func deleteVideo(id: String) {
        var existing = loadAll()
        if let match = existing.first(where: { $0.id == id }) {
            try? FileManager.default.removeItem(at: videoURL(for: match))
            if let thumbURL = thumbnailURL(for: match) {
                try? FileManager.default.removeItem(at: thumbURL)
            }
        }
        existing.removeAll { $0.id == id }
        persistIndex(existing)
    }

    public func videoURL(for video: RecordedVideo) -> URL {
        baseDirectory.appendingPathComponent(video.fileName)
    }

    public func thumbnailURL(for video: RecordedVideo) -> URL? {
        guard let thumb = video.thumbnailFileName else { return nil }
        return baseDirectory.appendingPathComponent(thumb)
    }

    private func persistIndex(_ items: [RecordedVideo]) {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    private func generateThumbnail(for videoURL: URL, videoId: String) -> String? {
        let asset = AVURLAsset(url: videoURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 540, height: 960)
        guard let cgImage = try? generator.copyCGImage(at: CMTime(seconds: 0.2, preferredTimescale: 600), actualTime: nil) else {
            return nil
        }
        let uiImage = UIImage(cgImage: cgImage)
        guard let jpegData = uiImage.jpegData(compressionQuality: 0.8) else { return nil }
        let thumbName = "thumb_\(videoId).jpg"
        let thumbURL = baseDirectory.appendingPathComponent(thumbName)
        do {
            try jpegData.write(to: thumbURL, options: .atomic)
            return thumbName
        } catch {
            return nil
        }
    }
}
