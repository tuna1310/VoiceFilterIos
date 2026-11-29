import XCTest
import CoreGraphics
import UIKit
@testable import VoiceFilter_iOS

final class IsometricRendererTests: XCTestCase {
    func testIsometricChallengeOverlayRendersNonEmptyImage() {
        let size = CGSize(width: 390, height: 844)
        UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
        defer { UIGraphicsEndImageContext() }

        guard let ctx = UIGraphicsGetCurrentContext() else {
            return XCTFail("Failed to create CGContext")
        }

        IsometricSceneRenderer.renderChallengeOverlay(
            in: ctx,
            size: size,
            timeSeconds: 1.25,
            currentWord: "White",
            currentPhonetic: "/waɪt/",
            nextWord: "Brown",
            gateProgress: 0.45,
            isRunning: true,
            isGateSuccess: false,
            isGateFailure: false
        )

        let rendered = UIGraphicsGetImageFromCurrentImageContext()
        XCTAssertNotNil(rendered?.cgImage)
    }

    func testIsometricPreviewCardRendersNonEmptyImage() {
        let size = CGSize(width: 300, height: 340)
        UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
        defer { UIGraphicsEndImageContext() }

        guard let ctx = UIGraphicsGetCurrentContext() else {
            return XCTFail("Failed to create CGContext")
        }

        IsometricSceneRenderer.renderPreviewCard(
            in: ctx,
            size: size,
            word: "Turquoise",
            phonetic: "/ˈtɜːr.kɔɪz/",
            accentColor: UIColor(hex: 0x2F80ED),
            isLarge: true
        )

        let rendered = UIGraphicsGetImageFromCurrentImageContext()
        XCTAssertNotNil(rendered?.cgImage)
    }

    func testCompositorGateSnapshotResolutionAcrossTimeline() {
        let words = [
            WordItem(id: "w1", word: "Red", level: .basic, subject: "colors"),
            WordItem(id: "w2", word: "Blue", level: .basic, subject: "colors")
        ]
        let events = [
            GameTimelineEvent(type: .gameStart, timestampMs: 0, wordIndex: 0),
            GameTimelineEvent(type: .gateSpawn, timestampMs: 0, payload: "Red", wordIndex: 0),
            GameTimelineEvent(type: .gatePass, timestampMs: 1200, payload: "Red", wordIndex: 0),
            GameTimelineEvent(type: .gateSpawn, timestampMs: 1600, payload: "Blue", wordIndex: 1)
        ]

        let midFirst = VideoCompositor.resolveGateSnapshot(atTimeMs: 900, events: events, words: words, timeLimitPerWordMs: 3000)
        XCTAssertEqual(midFirst.currentWord?.word, "Red")
        XCTAssertFalse(midFirst.isSuccess)
        XCTAssertEqual(midFirst.gateProgress, 0.3, accuracy: 0.01)

        let afterPass = VideoCompositor.resolveGateSnapshot(atTimeMs: 1390, events: events, words: words, timeLimitPerWordMs: 3000)
        XCTAssertTrue(afterPass.isSuccess)
        XCTAssertEqual(afterPass.runningScore, 10)
        XCTAssertGreaterThan(afterPass.gateProgress, 1.0)

        let secondGate = VideoCompositor.resolveGateSnapshot(atTimeMs: 2200, events: events, words: words, timeLimitPerWordMs: 3000)
        XCTAssertEqual(secondGate.currentWord?.word, "Blue")
        XCTAssertFalse(secondGate.isSuccess)
        XCTAssertEqual(secondGate.runningScore, 10)
    }
}
