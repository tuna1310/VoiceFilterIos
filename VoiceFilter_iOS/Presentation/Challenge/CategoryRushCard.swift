import SwiftUI

public struct CategoryRushCard: View {
    public let subjectTitle: String
    public let elapsedSeconds: Float
    public let uniqueWordsCount: Int
    public let currentPrompt: String?

    public init(
        subjectTitle: String,
        elapsedSeconds: Float,
        uniqueWordsCount: Int,
        currentPrompt: String?
    ) {
        self.subjectTitle = subjectTitle
        self.elapsedSeconds = elapsedSeconds
        self.uniqueWordsCount = uniqueWordsCount
        self.currentPrompt = currentPrompt
    }

    public var body: some View {
        let remaining = max(0, CategoryRushEvaluator.durationSeconds - Int(elapsedSeconds))

        VStack(spacing: 8) {
            HStack {
                Text("⚡ \(subjectTitle)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppTheme.neonCyan)

                Spacer()

                Text("\(remaining)s")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(remaining <= 5 ? AppTheme.errorRed : .white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Capsule())
            }

            HStack {
                if let prompt = currentPrompt, !prompt.isEmpty {
                    Text(prompt.uppercased())
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                Spacer()
                Text("\(uniqueWordsCount) words")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(AppTheme.neonGreen)
            }
        }
        .padding(14)
        .background(Color.black.opacity(0.76))
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(AppTheme.neonGreen.opacity(0.55), lineWidth: 1.5)
        )
        .padding(.horizontal, 16)
    }
}
