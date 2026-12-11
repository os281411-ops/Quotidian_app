import StoreKit

/// StoreKit 2 entitlements are OS-level and readable from any process for the
/// app (including its extensions) without an App Group — so the widget can
/// check subscription status directly, independent of the host app process.
enum WidgetEntitlement {
    static func isSubscribed() async -> Bool {
        #if DEBUG
        // Quotidian Dev: the Developer Menu's "Premium on" switch lives inside
        // the app, where the widget can't see it, and dev builds have no real
        // subscription. So the dev widget is always unlocked. The App Store
        // widget (Release) still checks the real subscription below.
        return true
        #else
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productType == .autoRenewable,
               transaction.revocationDate == nil {
                return true
            }
        }
        return false
        #endif
    }
}
