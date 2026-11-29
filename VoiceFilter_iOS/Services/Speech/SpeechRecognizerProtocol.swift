import Foundation
import CoreMedia

public enum SpeechRecognizerError: LocalizedError {
    case recognizerUnavailable

    public var errorDescription: String? {
        switch self {
        case .recognizerUnavailable: return "Speech recognizer is unavailable."
        }
    }
}

public enum SpeechRecognizerState: Equatable {
    case idle
    case listening
    case silenceTimeout
    case stopped
    case failed(String)
}

public protocol SpeechRecognizerDelegate: AnyObject {
    func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didRecognizePartialText text: String)
    func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didRecognizeFinalText text: String)
    func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didEncounterError error: Error)
    func speechRecognizerDidDetectSilenceTimeout(_ recognizer: SpeechRecognizerProtocol)
    func speechRecognizer(_ recognizer: SpeechRecognizerProtocol, didChangeAvailability available: Bool)
}

public protocol SpeechRecognizerProtocol: AnyObject {
    var delegate: SpeechRecognizerDelegate? { get set }
    var state: SpeechRecognizerState { get }
    var isRunning: Bool { get }
    var isOnDevice: Bool { get }
    var preferOnDevice: Bool { get set }
    var currentLocale: Locale { get set }

    func startTurn() throws
    func stopTurn()
    func appendAudioSampleBuffer(_ sampleBuffer: CMSampleBuffer)
    func stopRecognition()
    func retryAfterSilence() throws
}
