import SwiftUI

public struct IsometricGatePreviewCard: View {
    public let word: String
    public let phonetic: String?
    public let accentUIColor: UIColor
    public let isLarge: Bool

    public init(
        word: String,
        phonetic: String? = nil,
        accentUIColor: UIColor,
        isLarge: Bool = false
    ) {
        self.word = word
        self.phonetic = phonetic
        self.accentUIColor = accentUIColor
        self.isLarge = isLarge
    }

    public var body: some View {
        Canvas { context, size in
            context.withCGContext { cgContext in
                IsometricSceneRenderer.renderPreviewCard(
                    in: cgContext,
                    size: size,
                    word: word,
                    phonetic: phonetic,
                    accentColor: accentUIColor,
                    isLarge: isLarge
                )
            }
        }
    }
}
