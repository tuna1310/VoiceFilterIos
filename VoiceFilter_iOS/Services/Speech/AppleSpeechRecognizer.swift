import Foundation
import Speech
import CoreMedia

public final class AppleSpeechRecognizer: NSObject, SpeechRecognizerProtocol {
    public weak var delegate: SpeechRecognizerDelegate?

    public private(set) var state: SpeechRecognizerState = .idle
    public private(set) var isRunning: Bool = false
    public private(set) var isOnDevice: Bool = false
    public var preferOnDevice: Bool = true
    public var currentLocale: Locale = Locale(identifier: "en-US") {
        didSet {
            setupRecognizer()
        }
    }

    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    private let syncQueue = DispatchQueue(label: "com.voicefilter.speech.syncQueue")
    private var autoRestartTimer: Timer?
    private var mandatoryRestartTimer: Timer?
    private var shouldRestartAtNextFinalResult: Bool = false

    private var silenceRetriesInCurrentTurn: Int = 0
    private let maxSilenceRetriesPerTurn: Int = 2

    private let proactiveRestartWindowStart: TimeInterval = 45.0
    private let hardTimeoutThreshold: TimeInterval = 55.0

    public override init() {
        super.init()
        setupRecognizer()
    }

    deinit {
        stopRecognition()
    }

    private func setupRecognizer() {
        speechRecognizer = SFSpeechRecognizer(locale: currentLocale)
        speechRecognizer?.delegate = self
        isOnDevice = (speechRecognizer?.supportsOnDeviceRecognition ?? false) && preferOnDevice
    }

    public func startTurn() throws {
        var thrownError: Error?
        syncQueue.sync {
            silenceRetriesInCurrentTurn = 0
            state = .listening
            do {
                try startSessionInternal()
            } catch {
                state = .failed(error.localizedDescription)
                thrownError = error
            }
        }
        if let err = thrownError {
            delegate?.speechRecognizer(self, didEncounterError: err)
            throw err
        }
    }

    public func stopTurn() {
        syncQueue.async { [weak self] in
            self?.stopTurnInternal(nextState: .idle)
        }
    }

    public func retryAfterSilence() throws {
        try startTurn()
    }

    public func stopRecognition() {
        syncQueue.async { [weak self] in
            self?.stopTurnInternal(nextState: .stopped)
        }
    }

    private func stopTurnInternal(nextState: SpeechRecognizerState) {
        cleanupSession()
        state = nextState
        isRunning = false
        silenceRetriesInCurrentTurn = 0
        cancelTimersOnMain()
    }

    private func startSessionInternal() throws {
        cleanupSession()

        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            state = .failed(SpeechRecognizerError.recognizerUnavailable.localizedDescription)
            throw SpeechRecognizerError.recognizerUnavailable
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true

        let useOnDevice = preferOnDevice && recognizer.supportsOnDeviceRecognition
        request.requiresOnDeviceRecognition = useOnDevice
        isOnDevice = useOnDevice

        if #available(iOS 16.0, *) {
            request.addsPunctuation = false
        }

        recognitionRequest = request
        shouldRestartAtNextFinalResult = false

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                self.silenceRetriesInCurrentTurn = 0
                let text = result.bestTranscription.formattedString

                self.delegate?.speechRecognizer(self, didRecognizePartialText: text)

                if result.isFinal {
                    self.delegate?.speechRecognizer(self, didRecognizeFinalText: text)
                    if self.shouldRestartAtNextFinalResult && self.isRunning {
                        self.executeRestart(reason: "isFinal Boundary")
                    }
                }
            }

            if let error = error {
                self.handleError(error)
            }
        }

        isRunning = true
        scheduleWatchdogTimers()
    }

    public func appendAudioSampleBuffer(_ sampleBuffer: CMSampleBuffer) {
        syncQueue.async { [weak self] in
            guard let self = self,
                  self.isRunning,
                  self.state == .listening,
                  let request = self.recognitionRequest else {
                return
            }
            request.appendAudioSampleBuffer(sampleBuffer)
        }
    }

    private func handleError(_ error: Error) {
        let nsError = error as NSError
        let isSilenceTimeout = (nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 1110)
        let isSessionTimeout = (nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 203)
            || (nsError.domain == "kLSRErrorDomain" && nsError.code == 201)

        syncQueue.async { [weak self] in
            guard let self = self, self.isRunning else { return }

            if isSilenceTimeout {
                self.silenceRetriesInCurrentTurn += 1
                if self.silenceRetriesInCurrentTurn >= self.maxSilenceRetriesPerTurn {
                    self.stopTurnInternal(nextState: .silenceTimeout)
                    DispatchQueue.main.async { [weak self] in
                        guard let self = self else { return }
                        self.delegate?.speechRecognizerDidDetectSilenceTimeout(self)
                    }
                } else {
                    self.syncQueue.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                        guard let self = self, self.isRunning, self.state == .listening else { return }
                        self.executeRestartInternal(reason: "Silence Retry #\(self.silenceRetriesInCurrentTurn)")
                    }
                }
            } else if isSessionTimeout {
                self.executeRestartInternal(reason: "Session Timeout Recovery")
            } else {
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.delegate?.speechRecognizer(self, didEncounterError: error)
                }
            }
        }
    }

    private func scheduleWatchdogTimers() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.autoRestartTimer?.invalidate()
            self.mandatoryRestartTimer?.invalidate()

            self.autoRestartTimer = Timer.scheduledTimer(withTimeInterval: self.proactiveRestartWindowStart, repeats: false) { [weak self] _ in
                guard let self = self, self.isRunning else { return }
                self.shouldRestartAtNextFinalResult = true

                self.mandatoryRestartTimer = Timer.scheduledTimer(withTimeInterval: (self.hardTimeoutThreshold - self.proactiveRestartWindowStart), repeats: false) { [weak self] _ in
                    guard let self = self, self.isRunning else { return }
                    self.executeRestart(reason: "Mandatory 55s Ceiling")
                }
            }
        }
    }

    private func cancelTimersOnMain() {
        DispatchQueue.main.async { [weak self] in
            self?.autoRestartTimer?.invalidate()
            self?.autoRestartTimer = nil
            self?.mandatoryRestartTimer?.invalidate()
            self?.mandatoryRestartTimer = nil
        }
    }

    private func executeRestart(reason: String) {
        syncQueue.async { [weak self] in
            self?.executeRestartInternal(reason: reason)
        }
    }

    private func executeRestartInternal(reason: String) {
        guard isRunning else { return }
        cleanupSession()
        do {
            try startSessionInternal()
        } catch {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.delegate?.speechRecognizer(self, didEncounterError: error)
            }
        }
    }

    private func cleanupSession() {
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
    }
}

extension AppleSpeechRecognizer: SFSpeechRecognizerDelegate {
    public func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        delegate?.speechRecognizer(self, didChangeAvailability: available)
    }
}
