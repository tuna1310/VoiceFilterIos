import XCTest
@testable import VoiceFilter_iOS

final class VocabularyAndStorageTests: XCTestCase {
    func testSeedDatasetIntegrity() {
        let tempCache = FileManager.default.temporaryDirectory.appendingPathComponent("vf_cache_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tempCache) }

        let repo = VocabularyRepository(cacheDirectory: tempCache, autoSync: false)
        XCTAssertEqual(repo.allWords.count, 600)

        for subject in Subject.allCases {
            XCTAssertFalse(repo.getWords(for: subject).isEmpty, "Missing words for \(subject.key)")
        }
        XCTAssertFalse(repo.getTongueTwisters(difficulty: .basic).isEmpty)

        let ordered = repo.getWordsOrdered(for: .colors, difficulty: .basic, gameMode: .voiceRunner, startingAt: "colors_b_008")
        XCTAssertEqual(ordered.first?.id, "colors_b_008")
    }

    func testLocalVideoStoreSaveLoadDelete() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("vf_videos_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = LocalVideoStore(baseDirectory: tempDir)
        let dummySource = tempDir.appendingPathComponent("source.mp4")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        try Data("mp4".utf8).write(to: dummySource)

        let saved = try store.saveVideo(
            from: dummySource,
            subject: .colors,
            difficulty: .basic,
            gameMode: .voiceRunner,
            durationSeconds: 15,
            wordsCompleted: 5,
            score: 50,
            stars: 2
        )

        let loaded = store.loadAll()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.id, saved.id)
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.videoURL(for: saved).path))

        store.deleteVideo(id: saved.id)
        XCTAssertTrue(store.loadAll().isEmpty)
    }

    func testBookmarkAndPurchaseRepositories() {
        let suiteName = "vf_test_\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let bookmarks = BookmarkRepository(defaults: defaults)
        XCTAssertFalse(bookmarks.isBookmarked(subjectKey: "colors"))
        bookmarks.toggleBookmark(subjectKey: "colors")
        XCTAssertTrue(bookmarks.isBookmarked(subjectKey: "colors"))

        let purchases = PurchaseRepository(defaults: defaults)
        XCTAssertFalse(purchases.isPremium)
        purchases.purchasePremium(planId: "yearly")
        XCTAssertTrue(purchases.isPremium)
        XCTAssertTrue(purchases.restorePurchases())
    }
}
