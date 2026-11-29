import SwiftUI

public struct TongueTwisterCard: View {
    public let sentence: String
    public let highlightedIndices: Set<Int>
    public let phonetic: String?
    public let tip: String?
    public let fluencyPercent: Float
    public let isError: Bool

    public init(
        sentence: String,
        highlightedIndices: Set<Int>,
        phonetic: String?,
        tip: String?,
        fluencyPercent: Float,
        isError: Bool
    ) {
        self.sentence = sentence
        self.highlightedIndices = highlightedIndices
        self.phonetic = phonetic
        self.tip = tip
        self.fluencyPercent = fluencyPercent
        self.isError = isError
    }

    public var body: some View {
        let tokens = sentence.split(separator: " ").map(String.init)

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("👅 Tongue Twister")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(AppTheme.neonCyan)
                Spacer()
                Text("Fluency: \(Int(fluencyPercent * 100))%")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(AppTheme.neonGreen)
            }

            // Highlighted word flow
            WrappingWordFlow(tokens: tokens, highlightedIndices: highlightedIndices)

            if let phonetic = phonetic, !phonetic.isEmpty {
                Text(phonetic)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(hex: 0xFFE082))
            }

            if let tip = tip, !tip.isEmpty {
                Text("Tip: \(tip)")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.78))
            }
        }
        .padding(14)
        .background(Color.black.opacity(0.76))
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(isError ? AppTheme.errorRed : AppTheme.neonCyan.opacity(0.55), lineWidth: 1.5)
        )
        .padding(.horizontal, 16)
    }
}

private struct WrappingWordFlow: View {
    let tokens: [String]
    let highlightedIndices: Set<Int>

    var body: some View {
        let composed = tokens.enumerated().reduce(Text("")) { acc, pair in
            let (idx, token) = pair
            let isHit = highlightedIndices.contains(idx)
            let wordText = Text(token + (idx < tokens.count - 1 ? " " : ""))
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(isHit ? AppTheme.neonGreen : .white)
            return acc + wordText
        }
        composed
            .fixedSize(horizontal: false, vertical: true)
    }
}
