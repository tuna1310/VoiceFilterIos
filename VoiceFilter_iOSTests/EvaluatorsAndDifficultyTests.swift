import XCTest
@testable import VoiceFilter_iOS

final class EvaluatorsAndDifficultyTests: XCTestCase {
    func testDifficultyConfigValuesMatchSpec() {
        let b = DifficultyConfig.forLevel(.basic)
        XCTAssertEqual(b.timeLimitPerWordMs, 3000)
        XCTAssertEqual(b.phoneticMatchThreshold, 0.65, accuracy: 0.001)
        XCTAssertEqual(b.gateSpeedMultiplier, 1.0, accuracy: 0.001)

        let m = DifficultyConfig.forLevel(.medium)
        XCTAssertEqual(m.timeLimitPerWordMs, 2500)
        XCTAssertEqual(m.phoneticMatchThreshold, 0.80, accuracy: 0.001)
        XCTAssertEqual(m.gateSpeedMultiplier, 1.25, accuracy: 0.001)

        let a = DifficultyConfig.forLevel(.advanced)
        XCTAssertEqual(a.timeLimitPerWordMs, 2000)
        XCTAssertEqual(a.phoneticMatchThreshold, 0.90, accuracy: 0.001)
        XCTAssertEqual(a.gateSpeedMultiplier, 1.50, accuracy: 0.001)
    }

    func testTongueTwisterFluencyAndHighlighting() {
        let evaluator = TongueTwisterEvaluator()
        let target = "She sells seashells by the seashore"

        let clean = evaluator.evaluate(
            targetSentence: target,
            spokenText: "she sells seashells by the seashore",
            pausesBetweenWordsMs: [200, 300, 250]
        )
        XCTAssertEqual(clean.stars, 3)
        XCTAssertEqual(clean.matchedWordIndices.count, 6)
        XCTAssertEqual(clean.fluencyPercent, 1.0, accuracy: 0.001)

        let paused = evaluator.evaluate(
            targetSentence: target,
            spokenText: "she sells seashells by the seashore",
            pausesBetweenWordsMs: [2000, 2200, 1800]
        )
        XCTAssertLessThan(paused.fluencyPercent, clean.fluencyPercent)
    }

    func testCategoryRushStreamingTranscriptAndDeduplication() {
        let evaluator = CategoryRushEvaluator(allowedSubjectWords: ["Red", "Blue", "Green", "Yellow"])
        let results = evaluator.submitTranscript("red blue red yellow")

        let acceptedCount = results.filter {
            if case .accepted = $0 { return true }
            return false
        }.count
        XCTAssertEqual(acceptedCount, 3)
        XCTAssertEqual(evaluator.getScore(), 30)
        XCTAssertEqual(CategoryRushEvaluator.durationSeconds, 30)
    }
}
