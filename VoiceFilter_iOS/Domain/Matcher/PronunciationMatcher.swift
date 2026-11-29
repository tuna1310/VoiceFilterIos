import Foundation

public struct MatchResult: Equatable {
    public let isMatched: Bool
    public let reason: String
    public let score: Int

    public init(isMatched: Bool, reason: String, score: Int = 100) {
        self.isMatched = isMatched
        self.reason = reason
        self.score = isMatched ? score : 0
    }
}

public final class PronunciationMatcher {
    public static let shared = PronunciationMatcher()

    private let minimalPairRules: [String: [(word: String, level: DifficultyLevel)]] = [
        "ship": [("sheep", .advanced)],
        "sheep": [("ship", .advanced)],
        "fit": [("feet", .advanced)],
        "feet": [("fit", .advanced)],
        "pen": [("pan", .medium)],
        "pan": [("pen", .medium)],
        "bit": [("beat", .advanced)],
        "beat": [("bit", .advanced)],
        "sit": [("seat", .advanced)],
        "seat": [("sit", .advanced)],
        "live": [("leave", .advanced)],
        "leave": [("live", .advanced)]
    ]

    private let nearPhoneticPairs: [String: Set<String>] = [
        "ship": ["sheep"], "sheep": ["ship"],
        "fit": ["feet"], "feet": ["fit"],
        "bit": ["beat"], "beat": ["bit"],
        "sit": ["seat"], "seat": ["sit"],
        "live": ["leave"], "leave": ["live"]
    ]

    private let homophones: [String: Set<String>] = [
        "write": ["right"], "right": ["write"],
        "sun": ["son"], "son": ["sun"],
        "sea": ["see"], "see": ["sea"],
        "two": ["to", "too"], "to": ["two", "too"], "too": ["two", "to"],
        "their": ["there", "theyre"], "there": ["their", "theyre"], "theyre": ["their", "there"],
        "hear": ["here"], "here": ["hear"],
        "bare": ["bear"], "bear": ["bare"],
        "by": ["bye", "buy"], "bye": ["by", "buy"], "buy": ["by", "bye"],
        "flower": ["flour"], "flour": ["flower"],
        "knight": ["night"], "night": ["knight"],
        "know": ["no"], "no": ["know"],
        "mail": ["male"], "male": ["mail"],
        "meet": ["meat"], "meat": ["meet"],
        "pair": ["pear"], "pear": ["pair"],
        "peace": ["piece"], "piece": ["peace"],
        "plain": ["plane"], "plane": ["plain"],
        "rain": ["reign", "rein"], "reign": ["rain", "rein"], "rein": ["rain", "reign"],
        "road": ["rode"], "rode": ["road"],
        "some": ["sum"], "sum": ["some"],
        "steal": ["steel"], "steel": ["steal"],
        "tail": ["tale"], "tale": ["tail"],
        "weak": ["week"], "week": ["weak"],
        "which": ["witch"], "witch": ["which"],
        "whole": ["hole"], "hole": ["whole"],
        "wood": ["would"], "would": ["wood"]
    ]

    private let contractionGroups: [Set<String>] = [
        ["cant", "cannot", "can not"],
        ["dont", "do not"],
        ["wont", "will not"],
        ["its", "it is"],
        ["im", "i am"],
        ["ive", "i have"],
        ["ill", "i will"],
        ["id", "i would", "i had"],
        ["youre", "you are"],
        ["youve", "you have"],
        ["youll", "you will"],
        ["youd", "you would"],
        ["hes", "he is", "he has"],
        ["shes", "she is", "she has"],
        ["were", "we are"],
        ["weve", "we have"],
        ["well", "we will"],
        ["theyre", "they are"],
        ["theyve", "they have"],
        ["theyll", "they will"],
        ["thats", "that is"],
        ["theres", "there is"],
        ["whats", "what is"],
        ["lets", "let us"],
        ["isnt", "is not"],
        ["arent", "are not"],
        ["wasnt", "was not"],
        ["werent", "were not"],
        ["hasnt", "has not"],
        ["havent", "have not"],
        ["hadnt", "had not"],
        ["doesnt", "does not"],
        ["didnt", "did not"]
    ]

    public init() {}

    public func normalize(_ input: String) -> String {
        let lower = input.lowercased()
        let cleaned = lower.replacingOccurrences(of: "[^a-z0-9\\s]", with: "", options: .regularExpression)
        return cleaned
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Evaluates full phrase AND sliding-window trailing tokens from continuous speech transcripts.
    public func match(target: WordItem, candidateSpoken: String, level: DifficultyLevel) -> MatchResult {
        let normTarget = normalize(target.word)
        let normFull = normalize(candidateSpoken)
        guard !normTarget.isEmpty, !normFull.isEmpty else {
            return MatchResult(isMatched: false, reason: "Empty input")
        }

        // First try full candidate
        let directResult = matchSingleCandidate(target: target, normTarget: normTarget, normCandidate: normFull, level: level)
        if directResult.isMatched {
            return directResult
        }

        // Sliding window over recent words in continuous transcript (e.g. "red blue green" -> "green")
        let targetWordCount = max(normTarget.split(separator: " ").count, 1)
        let spokenTokens = normFull.split(separator: " ").map(String.init)
        if spokenTokens.count > targetWordCount {
            let maxWindow = min(spokenTokens.count, targetWordCount + 1)
            for windowSize in targetWordCount...maxWindow {
                let tailSlice = spokenTokens.suffix(windowSize).joined(separator: " ")
                let windowResult = matchSingleCandidate(target: target, normTarget: normTarget, normCandidate: tailSlice, level: level)
                if windowResult.isMatched {
                    return windowResult
                }
            }
            if let lastToken = spokenTokens.last {
                let lastResult = matchSingleCandidate(target: target, normTarget: normTarget, normCandidate: lastToken, level: level)
                if lastResult.isMatched {
                    return lastResult
                }
            }
        }

        return directResult
    }

    private func matchSingleCandidate(
        target: WordItem,
        normTarget: String,
        normCandidate: String,
        level: DifficultyLevel
    ) -> MatchResult {
        if normTarget == normCandidate {
            return MatchResult(isMatched: true, reason: "Exact match")
        }

        let variants = target.acceptedVariants.map { normalize($0) }
        if variants.contains(normCandidate) {
            return MatchResult(isMatched: true, reason: "Accepted variant")
        }

        for group in contractionGroups {
            if group.contains(normTarget) && group.contains(normCandidate) {
                return MatchResult(isMatched: true, reason: "Contraction match")
            }
        }

        if let homos = homophones[normTarget], homos.contains(normCandidate) {
            return MatchResult(isMatched: true, reason: "Homophone match")
        }

        if let rules = minimalPairRules[normTarget] {
            for (ruleWord, ruleLevel) in rules where normCandidate == ruleWord {
                if (level == .advanced && ruleLevel == .advanced) || (level == .medium && ruleLevel == .medium) {
                    return MatchResult(isMatched: false, reason: "Minimal pair rejected (\(normTarget) vs \(ruleWord))")
                }
            }
        }

        if level != .advanced, let nearSet = nearPhoneticPairs[normTarget], nearSet.contains(normCandidate) {
            return MatchResult(isMatched: true, reason: "Near phonetic match")
        }

        let targetMeta = DoubleMetaphone.encode(normTarget)
        let candMeta = DoubleMetaphone.encode(normCandidate)
        let metaMatch = !targetMeta.primary.isEmpty && (
            targetMeta.primary == candMeta.primary ||
            targetMeta.primary == candMeta.secondary ||
            (!targetMeta.secondary.isEmpty && targetMeta.secondary == candMeta.primary)
        )

        let levRatio = Levenshtein.similarityRatio(normTarget, normCandidate)

        if metaMatch {
            if level.requiresLevenshteinOnPhoneticMatch {
                if levRatio >= level.minimumLevenshteinThreshold {
                    return MatchResult(isMatched: true, reason: "Double Metaphone + Levenshtein \(Int(levRatio * 100))%")
                }
            } else {
                return MatchResult(isMatched: true, reason: "Double Metaphone match")
            }
        }

        let targetSoundex = Soundex.encode(normTarget)
        let candSoundex = Soundex.encode(normCandidate)
        if !targetSoundex.isEmpty && targetSoundex == candSoundex {
            if level != .advanced || levRatio >= level.minimumLevenshteinThreshold {
                return MatchResult(isMatched: true, reason: "Soundex match (\(targetSoundex))")
            }
        }

        if levRatio >= level.minimumLevenshteinThreshold {
            return MatchResult(isMatched: true, reason: "Levenshtein \(Int(levRatio * 100))%")
        }

        return MatchResult(isMatched: false, reason: "No match (\(Int(levRatio * 100))%)")
    }
}
