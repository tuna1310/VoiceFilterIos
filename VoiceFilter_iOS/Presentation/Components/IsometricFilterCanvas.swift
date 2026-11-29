import SwiftUI

public struct IsometricFilterCanvas: View {
    public let currentWord: WordItem?
    public let nextWord: WordItem?
    public let gateProgress: Float
    public let isRunning: Bool
    public let isGateSuccess: Bool
    public let isGateFailure: Bool

    public init(
        currentWord: WordItem?,
        nextWord: WordItem? = nil,
        gateProgress: Float = 0.0,
        isRunning: Bool = true,
        isGateSuccess: Bool = false,
        isGateFailure: Bool = false
    ) {
        self.currentWord = currentWord
        self.nextWord = nextWord
        self.gateProgress = gateProgress
        self.isRunning = isRunning
        self.isGateSuccess = isGateSuccess
        self.isGateFailure = isGateFailure
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                context.withCGContext { cgContext in
                    IsometricSceneRenderer.renderChallengeOverlay(
                        in: cgContext,
                        size: size,
                        timeSeconds: time,
                        currentWord: currentWord?.word,
                        currentPhonetic: currentWord?.phonetic,
                        nextWord: nextWord?.word,
                        gateProgress: CGFloat(gateProgress),
                        isRunning: isRunning,
                        isGateSuccess: isGateSuccess,
                        isGateFailure: isGateFailure
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}
