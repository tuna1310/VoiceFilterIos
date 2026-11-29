import SwiftUI

public struct PremiumView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var purchaseRepo: PurchaseRepository
    public let onClose: () -> Void

    @State private var selectedPlan: String = "yearly"

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    public var body: some View {
        let lang = settings.language

        ZStack {
            AppTheme.surfaceWhite.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Close button top-left
                    HStack {
                        Button(action: onClose) {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 34, height: 34)
                                .background(Color(hex: 0x202020))
                                .clipShape(Circle())
                        }
                        Spacer()
                    }

                    // Hero Banner with word bubbles
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.primaryBlue, AppTheme.heroGradientEnd],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 176)

                        VStack(spacing: 12) {
                            Text("WORCESTERSHIRE [WOOS-TER-SHEER]")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(AppTheme.primaryBlue)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(Color.white)
                                .cornerRadius(12)

                            Text("ONOMATOPOEIA [ON-OH-MAT-OH-PEE-UH]")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(AppTheme.primaryBlue)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(Color.white)
                                .cornerRadius(12)
                        }
                    }

                    // 2 Key Benefits
                    HStack(spacing: 24) {
                        HStack(spacing: 8) {
                            Image(systemName: "nosign")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(Color(hex: 0xE53935))
                            Text(L10n.t("Remove Ads", vi: "Gỡ Quảng Cáo", lang: lang))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(AppTheme.textPrimary)
                        }

                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(AppTheme.primaryBlue)
                            Text(L10n.t("No Watermark", vi: "Xóa Watermark", lang: lang))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(AppTheme.textPrimary)
                        }
                    }
                    .padding(.vertical, 4)

                    // Subscription Plans
                    VStack(spacing: 14) {
                        PlanCard(
                            title: L10n.t("Yearly:", vi: "Gói Năm:", lang: lang),
                            subtitle: L10n.t("$0.77/week", vi: "15.365 đ/tuần", lang: lang),
                            price: L10n.t("$39.99", vi: "799.000 đ", lang: lang),
                            isSelected: selectedPlan == "yearly"
                        ) {
                            selectedPlan = "yearly"
                        }

                        PlanCard(
                            title: L10n.t("Weekly:", vi: "Gói Tuần:", lang: lang),
                            subtitle: L10n.t("3 days free trial", vi: "3 ngày dùng thử", lang: lang),
                            price: L10n.t("$4.99", vi: "129.000 đ", lang: lang),
                            isSelected: selectedPlan == "weekly"
                        ) {
                            selectedPlan = "weekly"
                        }
                    }

                    Text(L10n.t("$39.99/year. Auto-renewable. Cancel anytime.", vi: "799.000 đ/năm. Tự động gia hạn. Hủy bất cứ lúc nào.", lang: lang))
                        .font(.system(size: 12))
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)

                    // CONTINUE CTA
                    Button(action: {
                        purchaseRepo.purchasePremium(planId: selectedPlan)
                        onClose()
                    }) {
                        Text(purchaseRepo.isPremium
                             ? L10n.t("PREMIUM ACTIVE", vi: "ĐÃ KÍCH HOẠT PREMIUM", lang: lang)
                             : L10n.t("CONTINUE", vi: "TIẾP TỤC", lang: lang))
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(AppTheme.primaryBlue)
                            .cornerRadius(27)
                    }

                    // Footer Links
                    HStack {
                        Spacer()
                        Text(L10n.t("Terms of Use", vi: "Điều khoản", lang: lang))
                            .underline()
                        Spacer()
                        Text(L10n.t("Privacy Policy", vi: "Bảo mật", lang: lang))
                            .underline()
                        Spacer()
                        Button(action: {
                            _ = purchaseRepo.restorePurchases()
                            onClose()
                        }) {
                            Text(L10n.t("Restore", vi: "Khôi phục", lang: lang))
                                .underline()
                        }
                        Spacer()
                    }
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
                    .padding(.bottom, 16)
                }
                .padding(20)
            }
        }
    }
}

private struct PlanCard: View {
    let title: String
    let subtitle: String
    let price: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                HStack(spacing: 12) {
                    Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                        .font(.system(size: 20))
                        .foregroundColor(isSelected ? AppTheme.primaryBlue : Color(hex: 0xCBD5E1))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(AppTheme.primaryBlue)
                        Text(subtitle)
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                Spacer()
                Text(price)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(AppTheme.primaryBlue)
            }
            .padding(16)
            .background(isSelected ? Color(hex: 0xF0F7FF) : Color(hex: 0xF7F8FA))
            .cornerRadius(18)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isSelected ? AppTheme.primaryBlue : Color(hex: 0xE5E7EB), lineWidth: isSelected ? 2 : 1)
            )
        }
    }
}
