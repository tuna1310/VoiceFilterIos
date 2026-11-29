import Foundation
import Combine

public final class BookmarkRepository: ObservableObject, BookmarkRepositoryProtocol {
    public static let shared = BookmarkRepository()

    @Published public private(set) var bookmarkedSubjectKeys: Set<String> = []
    @Published public private(set) var bookmarkedWordIds: Set<String> = []

    private let defaults: UserDefaults
    private let subjectsStorageKey = "voicefilter_bookmarked_subjects"
    private let wordsStorageKey = "voicefilter_bookmarked_words"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedSubjects = defaults.stringArray(forKey: subjectsStorageKey) ?? []
        self.bookmarkedSubjectKeys = Set(savedSubjects)
        let savedWords = defaults.stringArray(forKey: wordsStorageKey) ?? []
        self.bookmarkedWordIds = Set(savedWords)
    }

    public func toggleBookmark(subjectKey: String) {
        if bookmarkedSubjectKeys.contains(subjectKey) {
            bookmarkedSubjectKeys.remove(subjectKey)
        } else {
            bookmarkedSubjectKeys.insert(subjectKey)
        }
        defaults.set(Array(bookmarkedSubjectKeys), forKey: subjectsStorageKey)
    }

    public func isBookmarked(subjectKey: String) -> Bool {
        bookmarkedSubjectKeys.contains(subjectKey)
    }

    public func toggleWordBookmark(wordId: String) {
        if bookmarkedWordIds.contains(wordId) {
            bookmarkedWordIds.remove(wordId)
        } else {
            bookmarkedWordIds.insert(wordId)
        }
        defaults.set(Array(bookmarkedWordIds), forKey: wordsStorageKey)
    }

    public func isWordBookmarked(wordId: String) -> Bool {
        bookmarkedWordIds.contains(wordId)
    }
}
