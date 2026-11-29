import Foundation
import AVFoundation
import CoreImage
import CoreGraphics
import UIKit

public struct CompositorOptions {
    public var includeWatermark: Bool
    public var includeAudioMix: Bool
    public var includeGameHUD: Bool
    public var isSkinFilterOn: Bool
    public var isLipsFilterOn: Bool
    public var gameMode: GameModeType
    public var subject: Subject
    public var timeLimitPerWordMs: Int64
    public var bgmVolume: Float
    public var sfxVolume: Float

    public init(
        includeWatermark: Bool = true,
        includeAudioMix: Bool = true,
        includeGameHUD: Bool = true,
        isSkinFilterOn: Bool = false,
        isLipsFilterOn: Bool = false,
        gameMode: GameModeType = .voiceRunner,
        subject: Subject = .colors,
        timeLimitPerWordMs: Int64 = 3000,
        bgmVolume: Float = 0.22,
        sfxVolume: Float = 0.78
    ) {
        self.includeWatermark = includeWatermark
        self.includeAudioMix = includeAudioMix
        self.includeGameHUD = includeGameHUD
        self.isSkinFilterOn = isSkinFilterOn
        self.isLipsFilterOn = isLipsFilterOn
        self.gameMode = gameMode
        self.subject = subject
        self.timeLimitPerWordMs = timeLimitPerWordMs
        self.bgmVolume = bgmVolume
        self.sfxVolume = sfxVolume
    }
}

public enum VideoCompositorError: LocalizedError {
    case invalidSourceAsset
    case noVideoTrackFound
    case exportSessionFailed(String)
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .invalidSourceAsset: return "Source video file is invalid or missing."
        case .noVideoTrackFound: return "No video track found in recorded asset."
        case .exportSessionFailed(let msg): return "Video export failed: \(msg)"
        case .cancelled: return "Video export cancelled."
        }
    }
}

/// Timeline-driven instruction passed to IsometricVideoCompositor per composition range.
final class IsometricCompositionInstruction: NSObject, AVVideoCompositionInstructionProtocol {
    let timeRange: CMTimeRange
    let enablePostProcessing: Bool = true
    let containsTweening: Bool = true
    let requiredSourceTrackIDs: [NSValue]?
    let passthroughTrackID: CMPersistentTrackID = kCMPersistentTrackID_Invalid

    let sourceTrackID: CMPersistentTrackID
    let sourceTransform: CGAffineTransform
    let timelineEvents: [GameTimelineEvent]
    let words: [WordItem]
    let gameResult: GameResult
    let options: CompositorOptions
    let totalDurationSec: Double

    init(
        timeRange: CMTimeRange,
        sourceTrackID: CMPersistentTrackID,
        sourceTransform: CGAffineTransform,
        timelineEvents: [GameTimelineEvent],
        words: [WordItem],
        gameResult: GameResult,
        options: CompositorOptions,
        totalDurationSec: Double
    ) {
        self.timeRange = timeRange
        self.requiredSourceTrackIDs = [NSNumber(value: sourceTrackID)]
        self.sourceTrackID = sourceTrackID
        self.sourceTransform = sourceTransform
        self.timelineEvents = timelineEvents
        self.words = words
        self.gameResult = gameResult
        self.options = options
        self.totalDurationSec = totalDurationSec
        super.init()
    }
}

/// Custom AVVideoCompositing that burns beauty tints, the exact 3D Isometric Runway,
/// Cube Fox, Wooden Word Gates, HUD, Watermark & Result card directly into every exported frame.
final class IsometricVideoCompositor: NSObject, AVVideoCompositing {
    private let renderQueue = DispatchQueue(label: "com.voicefilter.compositor.renderQueue", qos: .userInitiated)
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var renderContext: AVVideoCompositionRenderContext?

    var sourcePixelBufferAttributes: [String: Any]? {
        [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)]
    }

    var requiredPixelBufferAttributesForRenderContext: [String: Any] {
        [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)]
    }

    func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext) {
        renderContext = newRenderContext
    }

    func startRequest(_ request: AVAsynchronousVideoCompositionRequest) {
        renderQueue.async { [weak self] in
            guard let self = self else { return }
            guard let instruction = request.videoCompositionInstruction as? IsometricCompositionInstruction else {
                request.finish(with: VideoCompositorError.exportSessionFailed("Invalid instruction"))
                return
            }
            guard let activeContext = self.renderContext,
                  let outputBuffer = activeContext.newPixelBuffer() else {
                request.finish(with: VideoCompositorError.exportSessionFailed("Failed to allocate pixel buffer"))
                return
            }

            let targetSize = activeContext.size
            let timeSec = max(request.compositionTime.seconds, 0.0)

            // 1. Render camera background (or deep blue gradient fallback)
            if let sourceBuffer = request.sourceFrame(byTrackID: instruction.sourceTrackID) {
                var image = CIImage(cvPixelBuffer: sourceBuffer)
                if !instruction.sourceTransform.isIdentity {
                    image = image.transformed(by: instruction.sourceTransform)
                }
                let extent = image.extent
                if extent.width > 0 && extent.height > 0 {
                    let scaleX = targetSize.width / extent.width
                    let scaleY = targetSize.height / extent.height
                    let scale = max(scaleX, scaleY)
                    let scaled = image
                        .transformed(by: CGAffineTransform(translationX: -extent.origin.x, y: -extent.origin.y))
                        .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
                    let dx = (targetSize.width - extent.width * scale) / 2.0
                    let dy = (targetSize.height - extent.height * scale) / 2.0
                    let positioned = scaled.transformed(by: CGAffineTransform(translationX: dx, y: dy))
                    self.ciContext.render(positioned, to: outputBuffer, bounds: CGRect(origin: .zero, size: targetSize), colorSpace: CGColorSpaceCreateDeviceRGB())
                }
            }

            // 2. Draw AR Isometric Scene + Beauty Filters + HUD + Watermark via CoreGraphics
            CVPixelBufferLockBaseAddress(outputBuffer, [])
            defer { CVPixelBufferUnlockBaseAddress(outputBuffer, []) }

            let width = CVPixelBufferGetWidth(outputBuffer)
            let height = CVPixelBufferGetHeight(outputBuffer)
            let bytesPerRow = CVPixelBufferGetBytesPerRow(outputBuffer)

            if let baseAddr = CVPixelBufferGetBaseAddress(outputBuffer),
               let cgContext = CGContext(
                   data: baseAddr,
                   width: width,
                   height: height,
                   bitsPerComponent: 8,
                   bytesPerRow: bytesPerRow,
                   space: CGColorSpaceCreateDeviceRGB(),
                   bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
               ) {
                // Flip CoreGraphics coordinates so y=0 is top-left (matching SwiftUI Canvas)
                cgContext.translateBy(x: 0, y: CGFloat(height))
                cgContext.scaleBy(x: 1, y: -1)

                Self.drawFrameOverlay(
                    in: cgContext,
                    size: CGSize(width: width, height: height),
                    timeSec: timeSec,
                    instruction: instruction
                )
            }

            request.finish(withComposedVideoFrame: outputBuffer)
        }
    }

    func cancelAllPendingVideoCompositionRequests() {
        renderQueue.sync {}
    }

    private static func drawFrameOverlay(
        in context: CGContext,
        size: CGSize,
        timeSec: Double,
        instruction: IsometricCompositionInstruction
    ) {
        let timeMs = Int64(timeSec * 1000.0)
        let snapshot = VideoCompositor.resolveGateSnapshot(
            atTimeMs: timeMs,
            events: instruction.timelineEvents,
            words: instruction.words,
            timeLimitPerWordMs: instruction.options.timeLimitPerWordMs
        )

        // Beauty tint filters
        if instruction.options.isSkinFilterOn {
            context.setFillColor(UIColor(red: 1.0, green: 243 / 255.0, blue: 224 / 255.0, alpha: 0.14).cgColor)
            context.fill(CGRect(origin: .zero, size: size))
        }
        if instruction.options.isLipsFilterOn {
            context.setFillColor(UIColor(red: 1.0, green: 64 / 255.0, blue: 129 / 255.0, alpha: 0.08).cgColor)
            context.fill(CGRect(origin: .zero, size: size))
        }

        // 3D Isometric Runway, Cube Fox, Word Gates
        IsometricSceneRenderer.renderChallengeOverlay(
            in: context,
            size: size,
            timeSeconds: timeSec,
            currentWord: snapshot.currentWord?.word,
            currentPhonetic: snapshot.currentWord?.phonetic,
            nextWord: snapshot.nextWord?.word,
            gateProgress: snapshot.gateProgress,
            isRunning: true,
            isGateSuccess: snapshot.isSuccess,
            isGateFailure: snapshot.isFailure
        )

        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }

        let u = size.width / 390.0

        // Top HUD Pill (Brand + Mode + Score at current time)
        if instruction.options.includeGameHUD {
            let hudRect = CGRect(x: 20 * u, y: 44 * u, width: 220 * u, height: 34 * u)
            let hudPath = UIBezierPath(roundedRect: hudRect, cornerRadius: 17 * u)
            context.setFillColor(UIColor.black.withAlphaComponent(0.60).cgColor)
            context.addPath(hudPath.cgPath)
            context.fillPath()

            let hudText = "Voice Filter • \(snapshot.runningScore) pts"
            let hudAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 13 * u, weight: .bold),
                .foregroundColor: UIColor.white
            ]
            let hudSize = (hudText as NSString).size(withAttributes: hudAttrs)
            (hudText as NSString).draw(
                at: CGPoint(x: hudRect.minX + 14 * u, y: hudRect.midY - hudSize.height / 2.0),
                withAttributes: hudAttrs
            )
        }

        // Watermark (bottom-right, hidden for Premium users)
        if instruction.options.includeWatermark {
            let wmText = "Voice Filter: Speak Challenge"
            let shadow = NSShadow()
            shadow.shadowColor = UIColor.black.withAlphaComponent(0.7)
            shadow.shadowBlurRadius = 3 * u
            let wmAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12 * u, weight: .bold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.85),
                .shadow: shadow
            ]
            let wmSize = (wmText as NSString).size(withAttributes: wmAttrs)
            (wmText as NSString).draw(
                at: CGPoint(x: size.width - wmSize.width - 18 * u, y: size.height - wmSize.height - 24 * u),
                withAttributes: wmAttrs
            )
        }
    }
}

public struct CompositedGateSnapshot: Equatable {
    public let currentWord: WordItem?
    public let nextWord: WordItem?
    public let gateProgress: CGFloat
    public let isSuccess: Bool
    public let isFailure: Bool
    public let runningScore: Int
}

public final class VideoCompositor {
    public static let shared = VideoCompositor()

    private init() {}

    public static func resolveGateSnapshot(
        atTimeMs timeMs: Int64,
        events: [GameTimelineEvent],
        words: [WordItem],
        timeLimitPerWordMs: Int64
    ) -> CompositedGateSnapshot {
        guard !words.isEmpty else {
            return CompositedGateSnapshot(currentWord: nil, nextWord: nil, gateProgress: 0, isSuccess: false, isFailure: false, runningScore: 0)
        }

        var activeIndex = 0
        var lastSpawnMs: Int64 = 0
        var activeSuccess = false
        var activeFailure = false
        var passTimeMs: Int64? = nil
        var score = 0

        for event in events where event.timestampMs <= timeMs {
            switch event.type {
            case .gateSpawn:
                activeIndex = min(max(event.wordIndex, 0), words.count - 1)
                lastSpawnMs = event.timestampMs
                activeSuccess = false
                activeFailure = false
                passTimeMs = nil
            case .gatePass:
                score += 10
                if event.wordIndex == activeIndex {
                    activeSuccess = true
                    activeFailure = false
                    passTimeMs = event.timestampMs
                }
            case .gateCrash, .wordTimeout:
                if event.wordIndex == activeIndex {
                    activeFailure = true
                    activeSuccess = false
                    passTimeMs = event.timestampMs
                }
            default:
                break
            }
        }

        let currentWord = words[activeIndex]
        let nextWord = (activeIndex + 1 < words.count) ? words[activeIndex + 1] : nil
        let limit = max(timeLimitPerWordMs, 500)

        let progress: CGFloat
        if let pt = passTimeMs {
            let extra = min(max(CGFloat(timeMs - pt) / 380.0, 0.0), 1.0) * 0.5
            progress = 1.0 + extra
        } else {
            progress = min(max(CGFloat(timeMs - lastSpawnMs) / CGFloat(limit), 0.0), 1.0)
        }

        return CompositedGateSnapshot(
            currentWord: currentWord,
            nextWord: nextWord,
            gateProgress: progress,
            isSuccess: activeSuccess,
            isFailure: activeFailure,
            runningScore: score
        )
    }

    public func compositeVideo(
        rawVideoURL: URL,
        timelineEvents: [GameTimelineEvent],
        words: [WordItem],
        gameResult: GameResult,
        options: CompositorOptions = CompositorOptions(),
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        guard FileManager.default.fileExists(atPath: rawVideoURL.path) else {
            completion(.failure(VideoCompositorError.invalidSourceAsset))
            return
        }

        let asset = AVURLAsset(url: rawVideoURL, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        asset.loadValuesAsynchronously(forKeys: ["tracks", "duration"]) { [weak self] in
            guard let self = self else { return }

            var error: NSError?
            guard asset.statusOfValue(forKey: "tracks", error: &error) == .loaded, error == nil else {
                DispatchQueue.main.async {
                    completion(.failure(error ?? VideoCompositorError.invalidSourceAsset))
                }
                return
            }

            guard let videoTrack = asset.tracks(withMediaType: .video).first else {
                DispatchQueue.main.async {
                    completion(.failure(VideoCompositorError.noVideoTrackFound))
                }
                return
            }

            self.performComposition(
                sourceAsset: asset,
                sourceVideoTrack: videoTrack,
                timelineEvents: timelineEvents,
                words: words,
                gameResult: gameResult,
                options: options,
                completion: completion
            )
        }
    }

    private func performComposition(
        sourceAsset: AVURLAsset,
        sourceVideoTrack: AVAssetTrack,
        timelineEvents: [GameTimelineEvent],
        words: [WordItem],
        gameResult: GameResult,
        options: CompositorOptions,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let composition = AVMutableComposition()
        let totalDuration = sourceAsset.duration
        guard totalDuration.seconds > 0 else {
            DispatchQueue.main.async { completion(.failure(VideoCompositorError.invalidSourceAsset)) }
            return
        }

        guard let compVideoTrack = composition.addMutableTrack(
            withMediaType: .video,
            preferredTrackID: kCMPersistentTrackID_Invalid
        ) else {
            DispatchQueue.main.async { completion(.failure(VideoCompositorError.noVideoTrackFound)) }
            return
        }

        do {
            try compVideoTrack.insertTimeRange(
                CMTimeRange(start: .zero, duration: totalDuration),
                of: sourceVideoTrack,
                at: .zero
            )
        } catch {
            DispatchQueue.main.async { completion(.failure(error)) }
            return
        }

        var audioMixParameters: [AVMutableAudioMixInputParameters] = []
        if let sourceAudioTrack = sourceAsset.tracks(withMediaType: .audio).first,
           let compAudioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
            try? compAudioTrack.insertTimeRange(CMTimeRange(start: .zero, duration: totalDuration), of: sourceAudioTrack, at: .zero)
            let micParam = AVMutableAudioMixInputParameters(track: compAudioTrack)
            micParam.setVolume(1.0, at: .zero)
            audioMixParameters.append(micParam)
        }

        if options.includeAudioMix {
            mixBGMAndSFX(into: composition, totalDuration: totalDuration, timelineEvents: timelineEvents, options: options, audioMixParameters: &audioMixParameters)
        }

        let audioMix = AVMutableAudioMix()
        audioMix.inputParameters = audioMixParameters

        let renderSize = CGSize(width: AppConfiguration.videoTargetWidth, height: AppConfiguration.videoTargetHeight)
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = renderSize
        videoComposition.frameDuration = CMTime(value: 1, timescale: Int32(AppConfiguration.videoFPS))
        videoComposition.customVideoCompositorClass = IsometricVideoCompositor.self

        let instruction = IsometricCompositionInstruction(
            timeRange: CMTimeRange(start: .zero, duration: totalDuration),
            sourceTrackID: compVideoTrack.trackID,
            sourceTransform: sourceVideoTrack.preferredTransform,
            timelineEvents: timelineEvents,
            words: words,
            gameResult: gameResult,
            options: options,
            totalDurationSec: totalDuration.seconds
        )
        videoComposition.instructions = [instruction]

        exportFinalMP4(composition: composition, videoComposition: videoComposition, audioMix: audioMix, completion: completion)
    }

    private func mixBGMAndSFX(
        into composition: AVMutableComposition,
        totalDuration: CMTime,
        timelineEvents: [GameTimelineEvent],
        options: CompositorOptions,
        audioMixParameters: inout [AVMutableAudioMixInputParameters]
    ) {
        let totalDurationSec = totalDuration.seconds

        if options.bgmVolume > 0,
           let bgmURL = SoundEffectManager.locateAudioURL(name: "bgm", ext: "wav") {
            let bgmAsset = AVURLAsset(url: bgmURL)
            if let bgmTrack = bgmAsset.tracks(withMediaType: .audio).first,
               let compBGM = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
                let bgmDur = bgmAsset.duration.seconds
                if bgmDur > 0 {
                    var t: Double = 0.0
                    while t < totalDurationSec {
                        let chunk = min(totalDurationSec - t, bgmDur)
                        let range = CMTimeRange(start: .zero, duration: CMTime(seconds: chunk, preferredTimescale: 600))
                        try? compBGM.insertTimeRange(range, of: bgmTrack, at: CMTime(seconds: t, preferredTimescale: 600))
                        t += chunk
                    }
                    let param = AVMutableAudioMixInputParameters(track: compBGM)
                    param.setVolume(options.bgmVolume, at: .zero)
                    audioMixParameters.append(param)
                }
            }
        }

        guard options.sfxVolume > 0,
              let compSFX = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            return
        }

        let dingAsset = SoundEffectManager.locateAudioURL(name: "ding", ext: "wav").map { AVURLAsset(url: $0) }
        let buzzAsset = SoundEffectManager.locateAudioURL(name: "buzz", ext: "wav").map { AVURLAsset(url: $0) }
        let crashAsset = SoundEffectManager.locateAudioURL(name: "crash", ext: "wav").map { AVURLAsset(url: $0) }

        for event in timelineEvents {
            let eventSec = Double(event.timestampMs) / 1000.0
            guard eventSec >= 0 && eventSec < totalDurationSec else { continue }
            let targetAsset: AVURLAsset?
            switch event.type {
            case .gatePass: targetAsset = dingAsset
            case .gateCrash: targetAsset = crashAsset
            case .wordTimeout: targetAsset = buzzAsset
            default: targetAsset = nil
            }
            if let sfx = targetAsset, let track = sfx.tracks(withMediaType: .audio).first {
                let dur = min(sfx.duration, CMTime(seconds: 1.0, preferredTimescale: 600))
                try? compSFX.insertTimeRange(CMTimeRange(start: .zero, duration: dur), of: track, at: CMTime(seconds: eventSec, preferredTimescale: 600))
            }
        }

        let sfxParam = AVMutableAudioMixInputParameters(track: compSFX)
        sfxParam.setVolume(options.sfxVolume, at: .zero)
        audioMixParameters.append(sfxParam)
    }

    private func exportFinalMP4(
        composition: AVComposition,
        videoComposition: AVVideoComposition,
        audioMix: AVAudioMix,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("VoiceFilter_Composited_\(UUID().uuidString).mp4")
        try? FileManager.default.removeItem(at: outputURL)

        guard let exportSession = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
            DispatchQueue.main.async {
                completion(.failure(VideoCompositorError.exportSessionFailed("Cannot initialize AVAssetExportSession.")))
            }
            return
        }

        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.videoComposition = videoComposition
        exportSession.audioMix = audioMix
        exportSession.shouldOptimizeForNetworkUse = true

        exportSession.exportAsynchronously {
            DispatchQueue.main.async {
                switch exportSession.status {
                case .completed:
                    completion(.success(outputURL))
                case .failed:
                    completion(.failure(exportSession.error ?? VideoCompositorError.exportSessionFailed("Unknown error")))
                case .cancelled:
                    completion(.failure(VideoCompositorError.cancelled))
                default:
                    completion(.failure(VideoCompositorError.exportSessionFailed("Unexpected status: \(exportSession.status.rawValue)")))
                }
            }
        }
    }
}
