import SwiftUI

public struct CountdownBannerView: View {
    @EnvironmentObject private var settings: SettingsRepository
    public let count: Int

    public init(count: Int) {
        self.count = count
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()

            VStack(spacing: 12) {
                Text("\(count)")
                    .font(.system(size: 96, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: 0x00FFCC))

                Text(L10n.t("READY!", vi: "SẴN SÀNG!", lang: settings.language))
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
            }
        }
    }
}
