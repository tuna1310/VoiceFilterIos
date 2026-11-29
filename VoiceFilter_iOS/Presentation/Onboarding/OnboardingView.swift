import SwiftUI

private struct OnboardingSlide: Identifiable {
    let id = UUID()
    let icon: String
    let titleEn: String
    let titleVi: String
    let descEn: String
    let descVi: String
    let color: Color
}

public struct OnboardingView: View {
    @EnvironmentObject private var settings: SettingsRepository
    public let onFinish: () -> Void

    @State private var currentPage = 0

    private let slides: [OnboardingSlide] = [
        OnboardingSlide(
            icon: "figure.run",
            titleEn: "Voice-Controlled AR Filter",
            titleVi: "Bộ lọc AR điều khiển bằng giọng nói",
            descEn: "Record 9:16 selfie videos while speaking English words aloud to guide your cube fox through 3D gates.",
            descVi: "Quay video selfie 9:16 vừa đọc to từ tiếng Anh để dẫn chú cáo vượt các cổng gỗ 3D.",
            color: AppTheme.primaryBlue
        ),
        OnboardingSlide(
            icon: "waveform.badge.mic",
            titleEn: "Real-Time Speech Scoring",
            titleVi: "Nhận diện & Chấm phát âm tức thì",
            descEn: "On-device speech recognition with smart phonetic matching, reaction timers, and instant visual feedback.",
            descVi: "Nhận diện giọng nói ngay trên thiết bị với thuật toán ngữ âm thông minh và phản hồi tức thì.",
            color: Color(hex: 0xFFA726)
        ),
        OnboardingSlide(
            icon: "square.and.arrow.up.fill",
            titleEn: "3 Modes & 1-Tap Viral Share",
            titleVi: "3 Chế độ chơi & Chia sẻ 1-chạm",
            descEn: "Play Voice Runner, Tongue Twisters & Category Rush, then export MP4 clips straight to TikTok & Reels.",
            descVi: "Chơi Voice Runner, Líu lưỡi & Đua từ 30s rồi xuất file MP4 đăng ngay lên TikTok & Reels.",
            color: Color(hex: 0x10B981)
        )
    ]

    public init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }

    public var body: some View {
        let lang = settings.language

        ZStack {
            AppTheme.backgroundLight.ignoresSafeArea()

            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button(L10n.t("Skip", vi: "Bỏ qua", lang: lang)) {
                        onFinish()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppTheme.textSecondary)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                }

                TabView(selection: $currentPage) {
                    ForEach(0..<slides.count, id: \.self) { idx in
                        let slide = slides[idx]
                        VStack(spacing: 24) {
                            ZStack {
                                Circle()
                                    .fill(slide.color.opacity(0.12))
                                    .frame(width: 156, height: 156)

                                Image(systemName: slide.icon)
                                    .font(.system(size: 64, weight: .bold))
                                    .foregroundColor(slide.color)
                            }

                            Text(L10n.t(slide.titleEn, vi: slide.titleVi, lang: lang))
                                .font(.system(size: 26, weight: .black, design: .rounded))
                                .foregroundColor(AppTheme.textPrimary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)

                            Text(L10n.t(slide.descEn, vi: slide.descVi, lang: lang))
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                                .lineSpacing(4)
                        }
                        .tag(idx)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))

                Button(action: {
                    if currentPage < slides.count - 1 {
                        withAnimation { currentPage += 1 }
                    } else {
                        onFinish()
                    }
                }) {
                    Text(
                        currentPage == slides.count - 1
                            ? L10n.t("Get Started", vi: "Bắt Đầu Ngay", lang: lang)
                            : L10n.t("Next", vi: "Tiếp Theo", lang: lang)
                    )
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(AppTheme.primaryBlue)
                    .cornerRadius(27)
                    .padding(.horizontal, 24)
                }
                .padding(.bottom, 28)
            }
        }
    }
}
