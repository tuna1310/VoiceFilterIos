import Foundation
import SwiftUI
import AVFoundation
import UIKit

public final class ChallengeViewModel: ObservableObject, SpeechRecognizerDelegate {
    @Published public var isSessionReady = false
    @Published public var isCameraAvailable = false
    @Published public var isRecording = false
    @Published public var selectedDurationSeconds: Int = 15
    @Published public var liveSpeechTranscript: String = ""
    @Published public var recordedVideoURL: URL?
    @Published public var showResultScreen = false
    @Published public var statusMessage: String?
    @Published public var currentCameraPosition: AVCaptureDevice.Position = .front
    @Published public var isFlashOn = false
    @Published public var isSkinFilterOn = false
    @Published public var isLipsFilterOn = false
    @Published public var isSfxEnabled = true
    @Published public var isBgmEnabled = true
    @Published public var isOnDeviceSpeech = false

    @Published public var isCompositingVideo = false
    @Published public var triggerErrorShake = false
    @Published public var gameState: GameState = .idle
    @Published public var showConfetti = false
    @Published public var bannerText: String? = nil
    @Published public var bannerIsMiss = false
    @Published public var highlightedWordIndices: Set<Int> = []
    @Published public var tongueTwisterFluency: Float = 1.0
    @Published public var uniqueWordsCount: Int = 0

    public let cameraManager = CameraManager()
    public let speechRecognizer = AppleSpeechRecognizer()
    public let videoRecorder = VideoRecorder(width: AppConfiguration.videoTargetWidth, height: AppConfiguration.videoTargetHeight)
    public let stateMachine = GameStateMachine()

    private let matcher = PronunciationMatcher.shared
    private let soundManager = SoundEffectManager.shared
    private let settings = SettingsRepository.shared
    private let purchaseRepo = PurchaseRepository.shared

    public private(set) var subject: Subject = .colors
    public private(set) var difficulty: DifficultyLevel = .basic
    public private(set) var gameMode: GameModeType = .voiceRunner
    public private(set) var words: [WordItem] = []
    public private(set) var lastGameResult: GameResult? = nil

    private var tongueTwisterEvaluator = TongueTwisterEvaluator()
    private var categoryRushEvaluator: CategoryRushEvaluator?
    private var pausesBetweenWordsMs: [Int64] = []
    private var lastWordTimestampMs: Int64 = 0

    private var countdownTimer: Timer?
    private var gameLoopTimer: Timer?
    private var confettiTimer: Timer?
    private var bannerTimer: Timer?
    private var shakeTimer: Timer?
    private var lastTickTime: TimeInterval = 0
    private var lastGateSuccess: Bool? = nil

    private let hapticNotification = UINotificationFeedbackGenerator()

    public init() {
        isSfxEnabled = settings.isSfxEnabled
        isBgmEnabled = settings.isBgmEnabled
        speechRecognizer.preferOnDevice = settings.preferOnDeviceSpeech
        speechRecognizer.delegate = self
        cameraManager.speechRecognizer = speechRecognizer
        cameraManager.videoRecorder = videoRecorder
    }

    deinit {
        stopAll()
    }

    public func configure(
        subject: Subject,
        difficulty: DifficultyLevel,
        gameMode: GameModeType,
        words: [WordItem]
    ) {
        self.subject = subject
        self.difficulty = difficulty
        self.gameMode = gameMode
        self.words = words.isEmpty ? Self.fallbackWords(for: subject) : words
        if gameMode == .categoryRush {
            self.selectedDurationSeconds = CategoryRushEvaluator.durationSeconds
            self.categoryRushEvaluator = CategoryRushEvaluator(allowedSubjectWords: self.words.map { $0.word })
        }
        setupCameraSession()
    }

    private func setupCameraSession() {
        guard !isSessionReady else { return }
        cameraManager.setupSession { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let videoOk):
                self.isCameraAvailable = videoOk
                self.cameraManager.startSession()
                self.isSessionReady = true
                self.isOnDeviceSpeech = self.speechRecognizer.isOnDevice
            case .failure(let error):
                self.isCameraAvailable = false
                self.statusMessage = error.localizedDescription
            }
        }
    }

    public func selectDuration(_ seconds: Int) {
        guard !isRecording, gameMode != .categoryRush else { return }
        selectedDurationSeconds = seconds
    }

    public func toggleCameraFacing() {
        cameraManager.switchCamera()
        currentCameraPosition = cameraManager.currentCameraPosition
        if currentCameraPosition == .front {
            isFlashOn = false
        }
    }

    public func toggleFlash() {
        guard currentCameraPosition == .back else {
            statusMessage = L10n.t("Flash is only available on rear camera", vi: "Đèn flash chỉ dùng cho camera sau", lang: settings.language)
            return
        }
        isFlashOn.toggle()
        cameraManager.setFlash(enabled: isFlashOn)
    }

    public func toggleSkinFilter() {
        isSkinFilterOn.toggle()
        statusMessage = isSkinFilterOn ? "Skin glow filter ON" : "Skin glow filter OFF"
    }

    public func toggleLipsFilter() {
        isLipsFilterOn.toggle()
        statusMessage = isLipsFilterOn ? "Warm portrait tint ON" : "Warm portrait tint OFF"
    }

    public func toggleSfx() {
        isSfxEnabled.toggle()
        settings.isSfxEnabled = isSfxEnabled
        soundManager.updateVolumes()
    }

    public func toggleBgm() {
        isBgmEnabled.toggle()
        settings.isBgmEnabled = isBgmEnabled
        soundManager.updateVolumes()
        if isRecording {
            if isBgmEnabled { soundManager.startBGM() } else { soundManager.pauseBGM() }
        }
    }

    public func handleRecordButtonTap() {
        if isRecording {
            stopAndFinishEarly()
        } else {
            startCountdownAndRecord()
        }
    }

    public func startCountdownAndRecord() {
        guard hasSufficientDiskSpace() else {
            statusMessage = L10n.t("Low device storage (< 100MB). Free up space to record video.", vi: "Bộ nhớ trống dưới 100MB. Vui lòng dọn bớt dung lượng trước khi quay.", lang: settings.language)
            return
        }

        lastGameResult = nil
        lastGateSuccess = nil
        liveSpeechTranscript = ""
        highlightedWordIndices = []
        tongueTwisterFluency = 1.0
        uniqueWordsCount = 0
        pausesBetweenWordsMs.removeAll()
        lastWordTimestampMs = 0

        if gameMode == .categoryRush {
            categoryRushEvaluator = CategoryRushEvaluator(allowedSubjectWords: words.map { $0.word })
        }

        let effectiveDuration = gameMode.effectiveDuration(selectedSeconds: selectedDurationSeconds)
        let timePerWordMs = gameMode.timeLimitPerWordMs(for: difficulty)
        stateMachine.start(words: words, durationSeconds: effectiveDuration, timeLimitPerWordMs: timePerWordMs, gameMode: gameMode)
        gameState = stateMachine.state
        isRecording = true

        var cd = 3
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else { return }
            cd -= 1
            if cd > 0 {
                self.stateMachine.countdownTick(secondsRemaining: cd)
                self.gameState = self.stateMachine.state
            } else {
                timer.invalidate()
                self.stateMachine.countdownTick(secondsRemaining: 0)
                self.gameState = self.stateMachine.state
                self.beginActiveSession()
            }
        }
    }

    private func beginActiveSession() {
        do {
            speechRecognizer.preferOnDevice = settings.preferOnDeviceSpeech
            try speechRecognizer.startTurn()
            isOnDeviceSpeech = speechRecognizer.isOnDevice

            _ = try videoRecorder.startRecording()
            soundManager.startBGM()

            lastTickTime = CACurrentMediaTime()
            gameLoopTimer?.invalidate()
            gameLoopTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                let now = CACurrentMediaTime()
                let deltaMs = max(Int64((now - self.lastTickTime) * 1000), 16)
                self.lastTickTime = now

                self.stateMachine.tick(deltaMs: deltaMs)
                self.gameState = self.stateMachine.state

                if case .playing(let ps) = self.gameState {
                    if ps.isGateSuccess == false && self.lastGateSuccess != false {
                        self.triggerErrorFeedback()
                    }
                    self.lastGateSuccess = ps.isGateSuccess
                }

                if case .finished(let result) = self.gameState {
                    self.handleGameFinished(result: result)
                }
            }
        } catch {
            statusMessage = error.localizedDescription
            stopAndCancel()
        }
    }

    public func pauseGame() {
        guard isRecording else { return }
        stateMachine.pause()
        gameState = stateMachine.state
        soundManager.pauseBGM()
    }

    public func resumeGame() {
        stateMachine.resume()
        gameState = stateMachine.state
        lastTickTime = CACurrentMediaTime()
        soundManager.startBGM()
    }

    public func stopAndFinishEarly() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        if case .countdown = gameState {
            stopAndCancel()
            return
        }
        stateMachine.finishByUser()
        if case .finished(let result) = stateMachine.state {
            gameState = stateMachine.state
            handleGameFinished(result: result)
        }
    }

    public func resetForReplay() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        gameLoopTimer?.invalidate()
        gameLoopTimer = nil
        speechRecognizer.stopTurn()
        soundManager.stopBGM()
        isRecording = false
        isCompositingVideo = false
        showConfetti = false
        bannerText = nil
        triggerErrorShake = false
        liveSpeechTranscript = ""
        highlightedWordIndices = []
        tongueTwisterFluency = 1.0
        uniqueWordsCount = 0
        recordedVideoURL = nil
        lastGameResult = nil
        gameState = .idle
        if gameMode == .categoryRush {
            categoryRushEvaluator = CategoryRushEvaluator(allowedSubjectWords: words.map { $0.word })
        }
    }

    public func stopAndCancel() {
        countdownTimer?.invalidate()
        gameLoopTimer?.invalidate()
        speechRecognizer.stopTurn()
        soundManager.stopBGM()
        videoRecorder.cancelRecording()
        isRecording = false
        gameState = .idle
    }

    private func handleGameFinished(result: GameResult) {
        countdownTimer?.invalidate()
        countdownTimer = nil
        gameLoopTimer?.invalidate()
        gameLoopTimer = nil

        lastGameResult = result
        speechRecognizer.stopTurn()
        soundManager.stopBGM()
        if result.reason == .livesDepleted {
            soundManager.playCrash()
        }
        settings.updateHighScore(score: result.finalScore)

        videoRecorder.stopRecording { [weak self] recResult in
            guard let self = self else { return }
            self.isRecording = false
            switch recResult {
            case .success(let rawURL):
                self.compositeRecordedVideo(rawURL: rawURL, gameResult: result)
            case .failure(let error):
                self.statusMessage = error.localizedDescription
                self.gameState = .idle
            }
        }
    }

    private func compositeRecordedVideo(rawURL: URL, gameResult: GameResult) {
        isCompositingVideo = true
        let options = CompositorOptions(
            includeWatermark: !purchaseRepo.isPremium,
            includeAudioMix: true,
            includeGameHUD: true,
            isSkinFilterOn: isSkinFilterOn,
            isLipsFilterOn: isLipsFilterOn,
            gameMode: gameMode,
            subject: subject,
            timeLimitPerWordMs: gameMode.timeLimitPerWordMs(for: difficulty),
            bgmVolume: isBgmEnabled ? settings.bgmVolume : 0,
            sfxVolume: isSfxEnabled ? settings.sfxVolume : 0
        )

        VideoCompositor.shared.compositeVideo(
            rawVideoURL: rawURL,
            timelineEvents: stateMachine.timeline.allEvents,
            words: words,
            gameResult: gameResult,
            options: options
        ) { [weak self] compResult in
            guard let self = self else { return }
            self.isCompositingVideo = false
            switch compResult {
            case .success(let finalURL):
                self.recordedVideoURL = finalURL
                self.showResultScreen = true
            case .failure:
                self.recordedVideoURL = rawURL
                self.showResultScreen = true
            }
        }
    }

    // MARK: - SpeechRecognizerDelegate

    public func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didRecognizePartialText text: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.liveSpeechTranscript = text
            self.evaluateLiveSpeech(text)
        }
    }

    public func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didRecognizeFinalText text: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.liveSpeechTranscript = text
            self.evaluateLiveSpeech(text)
        }
    }

    public func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didEncounterError error: Error) {
        DispatchQueue.main.async { [weak self] in
            self?.statusMessage = error.localizedDescription
        }
    }

    public func speechRecognizerDidDetectSilenceTimeout(_ recognizer: SpeechRecognizerProtocol) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.isRecording else { return }
            try? self.speechRecognizer.retryAfterSilence()
        }
    }

    public func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didChangeAvailability available: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.isOnDeviceSpeech = recognizer.isOnDevice
        }
    }

    private func evaluateLiveSpeech(_ spoken: String) {
        guard case .playing(let ps) = gameState, !ps.isGateTransitioning else { return }

        switch gameMode {
        case .voiceRunner:
            guard let currentWord = ps.currentWord else { return }
            let result = matcher.match(target: currentWord, candidateSpoken: spoken, level: difficulty)
            if result.isMatched {
                triggerSuccessFeedback(points: 10)
                stateMachine.wordMatched(spokenWord: spoken, pointsAwarded: 10, advanceGate: true)
                gameState = stateMachine.state
            }

        case .tongueTwister:
            guard let currentWord = ps.currentWord else { return }
            let nowMs = Int64(ps.elapsedSeconds * 1000)
            if lastWordTimestampMs > 0 {
                pausesBetweenWordsMs.append(nowMs - lastWordTimestampMs)
            }
            lastWordTimestampMs = nowMs

            let eval = tongueTwisterEvaluator.evaluate(
                targetSentence: currentWord.word,
                spokenText: spoken,
                pausesBetweenWordsMs: pausesBetweenWordsMs,
                completionDurationSec: ps.elapsedSeconds
            )
            highlightedWordIndices = eval.matchedWordIndices
            tongueTwisterFluency = eval.fluencyPercent

            let targetCount = tongueTwisterEvaluator.tokenizeSentence(currentWord.word).count
            if targetCount > 0 && eval.matchedWordIndices.count == targetCount {
                triggerSuccessFeedback(points: eval.totalScore)
                pausesBetweenWordsMs.removeAll()
                lastWordTimestampMs = 0
                highlightedWordIndices = []
                stateMachine.wordMatched(spokenWord: spoken, pointsAwarded: eval.totalScore, advanceGate: true)
                gameState = stateMachine.state
            }

        case .categoryRush:
            guard let eval = categoryRushEvaluator else { return }
            let results = eval.submitTranscript(spoken)
            for res in results {
                switch res {
                case .accepted(let word, let count):
                    uniqueWordsCount = count
                    triggerSuccessFeedback(points: 10, customBanner: "Nice: \(word) (+10 pts)")
                    stateMachine.wordMatched(spokenWord: word, pointsAwarded: 10, advanceGate: false)
                    gameState = stateMachine.state
                case .duplicate(let word):
                    statusMessage = "Word '\(word)' already spoken!"
                case .notInSubject:
                    break
                }
            }
        }
    }

    private func triggerSuccessFeedback(points: Int, customBanner: String? = nil) {
        soundManager.playSuccess()
        hapticNotification.notificationOccurred(.success)
        showConfetti = true
        bannerIsMiss = false
        bannerText = customBanner ?? "🎉 Nice! +\(points) pts"

        confettiTimer?.invalidate()
        confettiTimer = Timer.scheduledTimer(withTimeInterval: 1.4, repeats: false) { [weak self] _ in
            self?.showConfetti = false
        }
        bannerTimer?.invalidate()
        bannerTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in
            self?.bannerText = nil
        }
    }

    private func triggerErrorFeedback() {
        soundManager.playError()
        hapticNotification.notificationOccurred(.error)
        triggerErrorShake = true
        bannerIsMiss = true
        bannerText = "💥 Missed! -1 life"

        shakeTimer?.invalidate()
        shakeTimer = Timer.scheduledTimer(withTimeInterval: 0.55, repeats: false) { [weak self] _ in
            self?.triggerErrorShake = false
        }
        bannerTimer?.invalidate()
        bannerTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in
            self?.bannerText = nil
        }
    }

    public func stopAll() {
        countdownTimer?.invalidate()
        gameLoopTimer?.invalidate()
        confettiTimer?.invalidate()
        bannerTimer?.invalidate()
        shakeTimer?.invalidate()
        speechRecognizer.stopTurn()
        soundManager.stopBGM()
        cameraManager.stopSession()
    }

    private func hasSufficientDiskSpace() -> Bool {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let free = attrs[.systemFreeSize] as? Int64 else {
            return true
        }
        return free >= AppConfiguration.minimumFreeDiskBytes
    }

    private static func fallbackWords(for subject: Subject) -> [WordItem] {
        [
            WordItem(id: "fb_1", word: "White", phonetic: "/waɪt/", tip: "Crisp T ending", level: .basic, subject: subject.key),
            WordItem(id: "fb_2", word: "Brown", phonetic: "/braʊn/", tip: "Glide AW into N", level: .basic, subject: subject.key),
            WordItem(id: "fb_3", word: "Black", phonetic: "/blæk/", tip: "Short A, crisp K", level: .basic, subject: subject.key),
            WordItem(id: "fb_4", word: "Green", phonetic: "/ɡriːn/", tip: "Hold long EE", level: .basic, subject: subject.key),
            WordItem(id: "fb_5", word: "Red", phonetic: "/rɛd/", tip: "Soft D ending", level: .basic, subject: subject.key)
        ]
    }
}
