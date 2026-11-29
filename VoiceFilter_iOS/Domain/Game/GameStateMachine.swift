import Foundation
import Combine

public final class GameStateMachine: ObservableObject {
    @Published public private(set) var state: GameState = .idle
    public let timeline = GameEventTimeline()

    private let gateTransitionDurationMs: Int64 = 380
    private var transitionTimerMs: Int64 = 0
    private var initialWords: [WordItem] = []
    private var initialDuration: Int = 60
    private var initialTimeLimitPerWord: Int64 = 3000
    private var initialGameMode: GameModeType = .voiceRunner

    public init() {}

    public func start(
        words: [WordItem],
        durationSeconds: Int = 60,
        timeLimitPerWordMs: Int64 = 3000,
        gameMode: GameModeType = .voiceRunner
    ) {
        guard !words.isEmpty else { return }
        self.initialWords = words
        self.initialDuration = durationSeconds
        self.initialTimeLimitPerWord = timeLimitPerWordMs
        self.initialGameMode = gameMode
        self.transitionTimerMs = 0
        timeline.clear()
        state = .countdown(secondsRemaining: 3)
    }

    public func countdownTick(secondsRemaining: Int) {
        if case .countdown = state {
            if secondsRemaining > 0 {
                state = .countdown(secondsRemaining: secondsRemaining)
            } else {
                startPlaying()
            }
        }
    }

    private func startPlaying() {
        let initialPlaying = PlayingState(
            words: initialWords,
            currentWordIndex: 0,
            livesRemaining: 3,
            maxLives: 3,
            score: 0,
            combo: 0,
            maxCombo: 0,
            elapsedSeconds: 0,
            maxDurationSeconds: initialDuration,
            wordElapsedMs: 0,
            wordTimeLimitMs: initialTimeLimitPerWord,
            gateProgress: 0.0,
            isGateSuccess: nil,
            consecutiveCorrect: 0,
            isGateTransitioning: false,
            bannerMessage: nil
        )
        state = .playing(state: initialPlaying)
        timeline.record(type: .gameStart, timestampMs: 0, wordIndex: 0)
        timeline.record(type: .gateSpawn, timestampMs: 0, payload: initialPlaying.currentWord?.word ?? "", wordIndex: 0)
    }

    public func tick(deltaMs: Int64) {
        guard case .playing(var ps) = state else { return }

        ps.elapsedSeconds += Float(deltaMs) / 1000.0
        let currentTotalMs = Int64(ps.elapsedSeconds * 1000)

        if ps.elapsedSeconds >= Float(ps.maxDurationSeconds) {
            finishGame(ps: ps, reason: .timeOut)
            return
        }

        if ps.isGateTransitioning {
            transitionTimerMs += deltaMs
            let progressExtra = Float(transitionTimerMs) / Float(gateTransitionDurationMs) * 0.5
            ps.gateProgress = min(1.0 + progressExtra, 1.5)

            if transitionTimerMs >= gateTransitionDurationMs {
                transitionTimerMs = 0
                ps.isGateTransitioning = false
                ps.isGateSuccess = nil
                ps.bannerMessage = nil
                ps.gateProgress = 0.0
                ps.wordElapsedMs = 0
                ps.currentWordIndex += 1

                if ps.currentWordIndex >= ps.words.count {
                    finishGame(ps: ps, reason: .completed)
                    return
                } else {
                    timeline.record(
                        type: .gateSpawn,
                        timestampMs: currentTotalMs,
                        payload: ps.currentWord?.word ?? "",
                        wordIndex: ps.currentWordIndex
                    )
                }
            }
            state = .playing(state: ps)
            return
        }

        ps.wordElapsedMs += deltaMs
        let progress = ps.wordTimeLimitMs > 0 ? min(Float(ps.wordElapsedMs) / Float(ps.wordTimeLimitMs), 1.0) : 0.0
        ps.gateProgress = progress

        if ps.wordElapsedMs >= ps.wordTimeLimitMs {
            if initialGameMode == .categoryRush {
                finishGame(ps: ps, reason: .timeOut)
            } else {
                handleWordWrongOrTimeout(ps: &ps, reason: "Word time limit reached", isTimeout: true)
            }
            return
        }

        state = .playing(state: ps)
    }

    public func wordMatched(spokenWord: String, pointsAwarded: Int = 10, advanceGate: Bool = true) {
        guard case .playing(var ps) = state, !ps.isGateTransitioning else { return }

        let currentTotalMs = Int64(ps.elapsedSeconds * 1000)
        ps.combo += 1
        ps.maxCombo = max(ps.maxCombo, ps.combo)
        ps.consecutiveCorrect += 1

        let comboBonus = ps.combo >= 5 ? 10 : (ps.combo >= 3 ? 5 : 0)
        let totalAdded = pointsAwarded + comboBonus
        ps.score += totalAdded
        ps.bannerMessage = "Nice! +\(totalAdded) pts"

        if advanceGate {
            ps.isGateSuccess = true
            ps.isGateTransitioning = true
            transitionTimerMs = 0
        }

        timeline.record(
            type: .gatePass,
            timestampMs: currentTotalMs,
            payload: ps.currentWord?.word ?? spokenWord,
            wordIndex: ps.currentWordIndex
        )
        state = .playing(state: ps)
    }

    public func wordWrong(reason: String) {
        guard case .playing(var ps) = state, !ps.isGateTransitioning else { return }
        handleWordWrongOrTimeout(ps: &ps, reason: reason, isTimeout: false)
    }

    private func handleWordWrongOrTimeout(ps: inout PlayingState, reason: String, isTimeout: Bool) {
        let currentTotalMs = Int64(ps.elapsedSeconds * 1000)
        ps.combo = 0
        ps.livesRemaining -= 1
        ps.isGateSuccess = false
        ps.isGateTransitioning = true
        ps.bannerMessage = "Missed! -1 life"
        transitionTimerMs = 0

        timeline.record(
            type: isTimeout ? .wordTimeout : .gateCrash,
            timestampMs: currentTotalMs,
            payload: "\(ps.currentWord?.word ?? "") - \(reason)",
            wordIndex: ps.currentWordIndex
        )

        if ps.livesRemaining <= 0 {
            finishGame(ps: ps, reason: .livesDepleted)
            return
        }

        state = .playing(state: ps)
    }

    public func pause() {
        if case .playing(let ps) = state {
            state = .paused(state: ps)
        }
    }

    public func resume() {
        if case .paused(let ps) = state {
            state = .playing(state: ps)
        }
    }

    public func finishByUser() {
        let res = buildCurrentResult()
        if case .playing(let ps) = state {
            timeline.record(type: .gameOver, timestampMs: Int64(ps.elapsedSeconds * 1000), payload: "Score: \(ps.score)", wordIndex: ps.currentWordIndex)
        }
        state = .finished(result: res)
    }

    public func restart() {
        start(words: initialWords, durationSeconds: initialDuration, timeLimitPerWordMs: initialTimeLimitPerWord, gameMode: initialGameMode)
    }

    private func finishGame(ps: PlayingState, reason: FinishReason) {
        let completed = reason == .completed ? ps.words.count : ps.consecutiveCorrect
        let total = ps.words.count
        let accuracy = total > 0 ? min(Float(completed) / Float(total) * 100.0, 100.0) : 0.0

        let stars: Int
        if ps.score >= 100 || (total > 0 && completed >= total) {
            stars = 3
        } else if ps.score >= 50 || completed >= 5 {
            stars = 2
        } else {
            stars = 1
        }

        let result = GameResult(
            finalScore: ps.score,
            wordsCompleted: completed,
            totalWords: total,
            accuracyPercent: accuracy,
            maxCombo: ps.maxCombo,
            reason: reason,
            stars: stars,
            timeElapsedSeconds: ps.elapsedSeconds
        )

        timeline.record(type: .gameOver, timestampMs: Int64(ps.elapsedSeconds * 1000), payload: "Score: \(ps.score)", wordIndex: ps.currentWordIndex)
        state = .finished(result: result)
    }

    public func buildCurrentResult() -> GameResult {
        if case .finished(let res) = state {
            return res
        }
        let psOption: PlayingState? = {
            switch state {
            case .playing(let ps), .paused(let ps): return ps
            default: return nil
            }
        }()

        if let ps = psOption {
            let completed = ps.consecutiveCorrect
            let total = ps.words.count
            let accuracy = total > 0 ? min(Float(completed) / Float(total) * 100.0, 100.0) : 0.0
            let stars = ps.score >= 100 ? 3 : (ps.score >= 50 ? 2 : 1)
            return GameResult(
                finalScore: ps.score,
                wordsCompleted: completed,
                totalWords: total,
                accuracyPercent: accuracy,
                maxCombo: ps.maxCombo,
                reason: .userQuit,
                stars: stars,
                timeElapsedSeconds: ps.elapsedSeconds
            )
        }

        return GameResult(
            finalScore: 0,
            wordsCompleted: 0,
            totalWords: initialWords.count,
            accuracyPercent: 0,
            maxCombo: 0,
            reason: .userQuit,
            stars: 1,
            timeElapsedSeconds: 0
        )
    }
}
