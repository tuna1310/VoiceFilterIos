import Foundation
import Combine

public final class PurchaseRepository: ObservableObject, PurchaseRepositoryProtocol {
    public static let shared = PurchaseRepository()

    @Published public private(set) var isPremium: Bool
    @Published public private(set) var activePlanId: String?

    private let defaults: UserDefaults
    private let premiumKey = "voicefilter_is_premium"
    private let planKey = "voicefilter_premium_plan"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isPremium = defaults.bool(forKey: premiumKey)
        self.activePlanId = defaults.string(forKey: planKey)
    }

    public func purchasePremium(planId: String) {
        isPremium = true
        activePlanId = planId
        defaults.set(true, forKey: premiumKey)
        defaults.set(planId, forKey: planKey)
    }

    @discardableResult
    public func restorePurchases() -> Bool {
        let restored = defaults.bool(forKey: premiumKey)
        isPremium = restored
        activePlanId = defaults.string(forKey: planKey)
        return restored
    }

    public func resetForTesting() {
        isPremium = false
        activePlanId = nil
        defaults.removeObject(forKey: premiumKey)
        defaults.removeObject(forKey: planKey)
    }
}
