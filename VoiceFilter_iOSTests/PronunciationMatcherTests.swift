import XCTest
@testable import VoiceFilter_iOS

final class PronunciationMatcherTests: XCTestCase {
    private let matcher = PronunciationMatcher.shared

    func testExactMatchAndNormalization() {
        let word = WordItem(id: "1", word: "Apple", level: .basic, subject: "daily_words")
        XCTAssertTrue(matcher.match(target: word, candidateSpoken: "apple!", level: .basic).isMatched)
    }

    func testAcceptedVariantMatch() {
        let word = WordItem(id: "2", word: "grey", level: .basic, subject: "colors", acceptedVariants: ["gray"])
        XCTAssertTrue(matcher.match(target: word, candidateSpoken: "gray", level: .basic).isMatched)
    }

    func testContractionAndHomophoneMatch() {
        let cant = WordItem(id: "3", word: "can't", level: .basic, subject: "daily_words")
        XCTAssertTrue(matcher.match(target: cant, candidateSpoken: "cannot", level: .medium).isMatched)

        let sea = WordItem(id: "4", word: "sea", level: .basic, subject: "travel_food")
        XCTAssertTrue(matcher.match(target: sea, candidateSpoken: "see", level: .basic).isMatched)
    }

    func testMinimalPairBlockedOnAdvancedAllowedOnBasic() {
        let ship = WordItem(id: "5", word: "ship", level: .advanced, subject: "vehicles")
        XCTAssertFalse(matcher.match(target: ship, candidateSpoken: "sheep", level: .advanced).isMatched)
        XCTAssertTrue(matcher.match(target: ship, candidateSpoken: "sheep", level: .basic).isMatched)
    }

    func testSlidingWindowContinuousTranscriptMatch() {
        let green = WordItem(id: "6", word: "green", level: .medium, subject: "colors")
        XCTAssertTrue(matcher.match(target: green, candidateSpoken: "red blue green", level: .medium).isMatched)
    }

    func testDoubleMetaphoneAndLevenshtein() {
        let meta1 = DoubleMetaphone.encode("phone")
        let meta2 = DoubleMetaphone.encode("fone")
        XCTAssertEqual(meta1.primary, meta2.primary)
        XCTAssertGreaterThanOrEqual(Levenshtein.similarityRatio("color", "colour"), 0.8)
        XCTAssertEqual(Soundex.encode("Robert"), Soundex.encode("Rupert"))
    }
}
