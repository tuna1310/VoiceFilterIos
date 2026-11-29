import XCTest
@testable import VoiceFilter_iOS

final class GameStateMachineTests: XCTestCase {
    private let sampleWords = [
        WordItem(id: "w1", word: "red", level: .basic, subject: "colors"),
        WordItem(id: "w2", word: "blue", level: .basic, subject: "colors"),
        WordItem(id: "w3", word: "green", level: .basic, subject: "colors"),
        WordItem(id: "w4", word: "black", level: .basic, subject: "colors")
    ]

    func testCountdownAndWordPassWithCombo() {
        let sm = GameStateMachine()
        sm.start(words: sampleWords, durationSeconds: 60, timeLimitPerWordMs: 3000)

        if case .countdown(let sec) = sm.state {
            XCTAssertEqual(sec, 3)
        } else {
            XCTFail("Expected countdown state")
        }

        sm.countdownTick(secondsRemaining: 2)
        sm.countdownTick(secondsRemaining: 0)

        guard case .playing(let ps) = sm.state else {
            return XCTFail("Expected playing state")
        }
        XCTAssertEqual(ps.livesRemaining, 3)
        XCTAssertEqual(ps.currentWord?.word, "red")

        // Pass word 1 -> +10
        sm.wordMatched(spokenWord: "red", pointsAwarded: 10)
        // Advance gate transition past 380ms
        sm.tick(deltaMs: 400)
        // Pass word 2 -> +10
        sm.wordMatched(spokenWord: "blue", pointsAwarded: 10)
        sm.tick(deltaMs: 400)
        // Pass word 3 -> combo=3 => +10 + 5 = +15 (total 35)
        sm.wordMatched(spokenWord: "green", pointsAwarded: 10)

        let res = sm.buildCurrentResult()
        XCTAssertEqual(res.finalScore, 35)
        XCTAssertEqual(res.maxCombo, 3)
        XCTAssertTrue(sm.timeline.allEvents.contains { $0.type == .gatePass && $0.wordIndex == 2 })
    }

    func testOutOfLivesFinishesGame() {
        let sm = GameStateMachine()
        sm.start(words: sampleWords, durationSeconds: 60, timeLimitPerWordMs: 1000)
        sm.countdownTick(secondsRemaining: 0)

        sm.wordWrong(reason: "miss 1")
        sm.tick(deltaMs: 400)
        sm.wordWrong(reason: "miss 2")
        sm.tick(deltaMs: 400)
        sm.wordWrong(reason: "miss 3")

        if case .finished(let result) = sm.state {
            XCTAssertEqual(result.reason, .livesDepleted)
            XCTAssertTrue(sm.timeline.allEvents.contains { $0.type == .gameOver })
        } else {
            XCTFail("Expected finished state when lives reach 0")
        }
    }

    func testPauseResumeAndFinishEarly() {
        let sm = GameStateMachine()
        sm.start(words: sampleWords, durationSeconds: 60, timeLimitPerWordMs: 3000)
        sm.countdownTick(secondsRemaining: 0)
        sm.pause()
        if case .paused = sm.state {} else { XCTFail("Expected paused") }
        sm.resume()
        if case .playing = sm.state {} else { XCTFail("Expected playing after resume") }
        sm.finishByUser()
        if case .finished(let res) = sm.state {
            XCTAssertEqual(res.reason, .userQuit)
        } else {
            XCTFail("Expected finished on user quit")
        }
    }
}
