import Foundation

public final class CategoryRushEvaluator {
    public static let durationSeconds: Int = 30

    private let normalizedAllowedSet: Set<String>
    private var _uniqueWordsSpoken: Set<String> = []

    public var uniqueWordsSpoken: Set<String> {
        _uniqueWordsSpoken
    }

    public enum SubmissionResult: Equatable {
        case accepted(word: String, totalUniqueCount: Int)
        case duplicate(word: String)
        case notInSubject(word: String)
    }

    public init(allowedSubjectWords: [String]) {
        self.normalizedAllowedSet = Set(
            allowedSubjectWords
                .map { CategoryRushEvaluator.normalize($0) }
                .filter { !$0.isEmpty }
        )
    }

    public static func normalize(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9]", with: "", options: .regularExpression)
    }

    public func submitWord(_ spokenWord: String) -> SubmissionResult {
        let norm = CategoryRushEvaluator.normalize(spokenWord)
        guard !norm.isEmpty else { return .notInSubject(word: spokenWord) }
        guard normalizedAllowedSet.contains(norm) else { return .notInSubject(word: spokenWord) }

        if _uniqueWordsSpoken.contains(norm) {
            return .duplicate(word: spokenWord)
        }

        _uniqueWordsSpoken.insert(norm)
        return .accepted(word: spokenWord, totalUniqueCount: _uniqueWordsSpoken.count)
    }

    /// Evaluates a continuous speech transcript by checking individual tokens and 2-word pairs.
    public func submitTranscript(_ transcript: String) -> [SubmissionResult] {
        let tokens = transcript
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespacesAndNewlines)
            .map { CategoryRushEvaluator.normalize($0) }
            .filter { !$0.isEmpty }

        guard !tokens.isEmpty else { return [] }

        var results: [SubmissionResult] = []
        for idx in tokens.indices {
            let single = tokens[idx]
            let res = submitWord(single)
            if case .accepted = res {
                results.append(res)
            } else if case .duplicate = res, idx == tokens.count - 1 {
                results.append(res)
            }

            if idx + 1 < tokens.count {
                let bigram = single + tokens[idx + 1]
                let bigramRes = submitWord(bigram)
                if case .accepted = bigramRes {
                    results.append(bigramRes)
                }
            }
        }
        return results
    }

    public func getScore() -> Int {
        _uniqueWordsSpoken.count * 10
    }

    public func getStars() -> Int {
        let count = _uniqueWordsSpoken.count
        if count >= 12 { return 3 }
        if count >= 6 { return 2 }
        return 1
    }

    public func reset() {
        _uniqueWordsSpoken.removeAll()
    }
}
