import Foundation

public final class TongueTwisterEvaluator {
    public static let maxAllowedPauseMs: Int64 = 1500

    public struct EvaluationResult: Equatable {
        public let accuracyPercent: Float
        public let fluencyPercent: Float
        public let totalScore: Int
        public let stars: Int
        public let matchedWordIndices: Set<Int>
        public let feedbackEn: String
        public let feedbackVi: String

        public init(
            accuracyPercent: Float,
            fluencyPercent: Float,
            totalScore: Int,
            stars: Int,
            matchedWordIndices: Set<Int>,
            feedbackEn: String,
            feedbackVi: String
        ) {
            self.accuracyPercent = accuracyPercent
            self.fluencyPercent = fluencyPercent
            self.totalScore = totalScore
            self.stars = stars
            self.matchedWordIndices = matchedWordIndices
            self.feedbackEn = feedbackEn
            self.feedbackVi = feedbackVi
        }
    }

    public init() {}

    public func tokenizeSentence(_ sentence: String) -> [String] {
        sentence
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespacesAndNewlines)
            .map { $0.lowercased().replacingOccurrences(of: "[^a-z0-9]", with: "", options: .regularExpression) }
            .filter { !$0.isEmpty }
    }

    public func calculateMatchedIndices(targetTokens: [String], spokenTokens: [String]) -> Set<Int> {
        var matched = Set<Int>()
        var spokenIdx = 0

        for targetIdx in 0..<targetTokens.count {
            let target = targetTokens[targetIdx]
            while spokenIdx < spokenTokens.count {
                let spoken = spokenTokens[spokenIdx]
                spokenIdx += 1
                if spoken == target || target.contains(spoken) || spoken.contains(target) {
                    matched.insert(targetIdx)
                    break
                }
            }
        }
        return matched
    }

    public func evaluate(
        targetSentence: String,
        spokenText: String,
        pausesBetweenWordsMs: [Int64] = [],
        completionDurationSec: Float = 0
    ) -> EvaluationResult {
        let targetTokens = tokenizeSentence(targetSentence)
        let spokenTokens = tokenizeSentence(spokenText)

        guard !targetTokens.isEmpty else {
            return EvaluationResult(
                accuracyPercent: 0,
                fluencyPercent: 0,
                totalScore: 0,
                stars: 1,
                matchedWordIndices: [],
                feedbackEn: "Empty prompt",
                feedbackVi: "Câu mẫu rỗng"
            )
        }

        let matchedIndices = calculateMatchedIndices(targetTokens: targetTokens, spokenTokens: spokenTokens)
        let accuracyPercent = min(max(Float(matchedIndices.count) / Float(targetTokens.count), 0.0), 1.0)

        let longPausesCount = pausesBetweenWordsMs.filter { $0 > TongueTwisterEvaluator.maxAllowedPauseMs }.count
        let fluencyPercent = min(max(1.0 - (Float(longPausesCount) * 0.15), 0.0), 1.0)

        let rawScore = (accuracyPercent * 70.0) + (fluencyPercent * 30.0)
        let totalScore = min(max(Int(rawScore), 0), 100)

        let stars: Int
        switch totalScore {
        case 85...100: stars = 3
        case 65..<85: stars = 2
        default: stars = 1
        }

        let (en, vi): (String, String)
        switch stars {
        case 3:
            en = "Awesome! Fluent and crystal-clear pronunciation!"
            vi = "Xuất sắc! Đọc trôi chảy và rất chuẩn xác!"
        case 2:
            en = "Good job! Keep your pace smooth and steady."
            vi = "Tốt! Chú ý giữ nhịp đọc liền mạch hơn nhé."
        default:
            en = "Keep practicing! Speak clearly word by word."
            vi = "Cần cố gắng thêm! Đọc chậm lại để rõ từng âm."
        }

        return EvaluationResult(
            accuracyPercent: accuracyPercent,
            fluencyPercent: fluencyPercent,
            totalScore: totalScore,
            stars: stars,
            matchedWordIndices: matchedIndices,
            feedbackEn: en,
            feedbackVi: vi
        )
    }
}
