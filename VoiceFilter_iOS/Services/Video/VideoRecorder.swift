import Foundation
import AVFoundation
import CoreVideo

public final class VideoRecorder {
    public enum RecorderState {
        case idle
        case recording
        case finishing
    }

    public private(set) var state: RecorderState = .idle
    public private(set) var outputURL: URL?

    private var assetWriter: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?
    private var audioInput: AVAssetWriterInput?

    private let writerQueue = DispatchQueue(label: "com.voicefilter.video.writerQueue", qos: .userInitiated)
    private var isSessionStarted = false
    private var hasReceivedVideoFrame = false

    private let targetWidth: Int
    private let targetHeight: Int

    public init(width: Int = AppConfiguration.videoTargetWidth, height: Int = AppConfiguration.videoTargetHeight) {
        self.targetWidth = width
        self.targetHeight = height
    }

    public func startRecording() throws -> URL {
        try writerQueue.sync {
            guard state == .idle else {
                throw VideoRecorderError.alreadyRecording
            }

            let tempDir = FileManager.default.temporaryDirectory
            let fileURL = tempDir.appendingPathComponent("VoiceFilter_\(UUID().uuidString).mp4")
            try? FileManager.default.removeItem(at: fileURL)

            let writer = try AVAssetWriter(outputURL: fileURL, fileType: .mp4)

            let videoSettings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: targetWidth,
                AVVideoHeightKey: targetHeight,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: AppConfiguration.videoBitrate,
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                    AVVideoExpectedSourceFrameRateKey: AppConfiguration.videoFPS
                ]
            ]
            let vInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
            vInput.expectsMediaDataInRealTime = true
            vInput.transform = .identity

            let adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: vInput,
                sourcePixelBufferAttributes: [
                    kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
                    kCVPixelBufferWidthKey as String: targetWidth,
                    kCVPixelBufferHeightKey as String: targetHeight
                ]
            )

            guard writer.canAdd(vInput) else {
                throw VideoRecorderError.cannotAddVideoInput
            }
            writer.add(vInput)

            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVNumberOfChannelsKey: 2,
                AVSampleRateKey: AppConfiguration.audioSampleRate,
                AVEncoderBitRateKey: AppConfiguration.audioBitrate
            ]
            let aInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            aInput.expectsMediaDataInRealTime = true
            guard writer.canAdd(aInput) else {
                throw VideoRecorderError.cannotAddAudioInput
            }
            writer.add(aInput)

            guard writer.startWriting() else {
                throw writer.error ?? VideoRecorderError.writerFailedToStart
            }

            self.assetWriter = writer
            self.videoInput = vInput
            self.pixelBufferAdaptor = adaptor
            self.audioInput = aInput
            self.outputURL = fileURL
            self.isSessionStarted = false
            self.hasReceivedVideoFrame = false
            self.state = .recording
            return fileURL
        }
    }

    public func appendVideoSampleBuffer(_ sampleBuffer: CMSampleBuffer) {
        writerQueue.async { [weak self] in
            guard let self = self,
                  self.state == .recording,
                  let writer = self.assetWriter,
                  let vInput = self.videoInput else { return }

            let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            if !self.isSessionStarted {
                writer.startSession(atSourceTime: pts)
                self.isSessionStarted = true
            }
            self.hasReceivedVideoFrame = true
            if vInput.isReadyForMoreMediaData {
                vInput.append(sampleBuffer)
            }
        }
    }

    public func appendAudioSampleBuffer(_ sampleBuffer: CMSampleBuffer) {
        writerQueue.async { [weak self] in
            guard let self = self,
                  self.state == .recording,
                  let writer = self.assetWriter,
                  let aInput = self.audioInput else { return }

            let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            if !self.isSessionStarted {
                writer.startSession(atSourceTime: pts)
                self.isSessionStarted = true
            }

            // If camera is denied (audio-only mode), inject a fallback solid gradient frame once
            if !self.hasReceivedVideoFrame, let adaptor = self.pixelBufferAdaptor,
               let pool = adaptor.pixelBufferPool,
               let fallbackBuffer = self.makeFallbackPixelBuffer(pool: pool) {
                if self.videoInput?.isReadyForMoreMediaData == true {
                    adaptor.append(fallbackBuffer, withPresentationTime: pts)
                    self.hasReceivedVideoFrame = true
                }
            }

            if aInput.isReadyForMoreMediaData {
                aInput.append(sampleBuffer)
            }
        }
    }

    public func stopRecording(completion: @escaping (Result<URL, Error>) -> Void) {
        writerQueue.async { [weak self] in
            guard let self = self,
                  self.state == .recording,
                  let writer = self.assetWriter,
                  let outputURL = self.outputURL else {
                DispatchQueue.main.async {
                    completion(.failure(VideoRecorderError.notRecording))
                }
                return
            }

            self.state = .finishing
            self.videoInput?.markAsFinished()
            self.audioInput?.markAsFinished()

            writer.finishWriting {
                DispatchQueue.main.async {
                    self.state = .idle
                    if writer.status == .completed {
                        completion(.success(outputURL))
                    } else {
                        completion(.failure(writer.error ?? VideoRecorderError.writerFailedToFinish))
                    }
                }
            }
        }
    }

    public func cancelRecording() {
        writerQueue.async { [weak self] in
            guard let self = self, self.state != .idle else { return }
            self.assetWriter?.cancelWriting()
            if let url = self.outputURL {
                try? FileManager.default.removeItem(at: url)
            }
            self.state = .idle
            self.outputURL = nil
        }
    }

    private func makeFallbackPixelBuffer(pool: CVPixelBufferPool) -> CVPixelBuffer? {
        var pb: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb) == kCVReturnSuccess, let buffer = pb else {
            return nil
        }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        if let base = CVPixelBufferGetBaseAddress(buffer) {
            let bytes = CVPixelBufferGetBytesPerRow(buffer) * CVPixelBufferGetHeight(buffer)
            memset(base, 0x24, bytes)
        }
        return buffer
    }
}

public enum VideoRecorderError: LocalizedError {
    case alreadyRecording
    case notRecording
    case cannotAddVideoInput
    case cannotAddAudioInput
    case writerFailedToStart
    case writerFailedToFinish

    public var errorDescription: String? {
        switch self {
        case .alreadyRecording: return "A recording session is already in progress."
        case .notRecording: return "No active recording session."
        case .cannotAddVideoInput: return "Unable to add video track to recorder."
        case .cannotAddAudioInput: return "Unable to add audio track to recorder."
        case .writerFailedToStart: return "Failed to start AVAssetWriter."
        case .writerFailedToFinish: return "Failed to finalize MP4 file."
        }
    }
}
