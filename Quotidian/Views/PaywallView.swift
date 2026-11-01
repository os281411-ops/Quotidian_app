import StoreKit
import SwiftUI

struct PaywallView: View {
    let trigger: PaywallTrigger
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProductID: String?
    @State private var isPurchasing = false
    @State private var showManageSubscription = false

    private var monthly: Product? {
        subscriptions.products.first { $0.id == SubscriptionManager.monthlyID }
    }

    private var annual: Product? {
        subscriptions.products.first { $0.id == SubscriptionManager.annualID }
    }

    private var selectedProduct: Product? {
        subscriptions.products.first { $0.id == selectedProductID } ?? annual ?? monthly
    }

    private var annualSavingsPercent: Int? {
        guard let monthly, let annual, monthly.price > 0 else { return nil }
        let yearlyAtMonthlyRate = monthly.price * 12
        guard yearlyAtMonthlyRate > annual.price else { return nil }
        let savings = (yearlyAtMonthlyRate - annual.price) / yearlyAtMonthlyRate * 100
        // .intValue on a Decimal computed via division can silently return 0 when the
        // result hits Decimal's 38-significant-digit precision ceiling (a Foundation
        // quirk, not a rounding choice) — go through doubleValue instead, which doesn't
        // have that failure mode.
        return Int(NSDecimalNumber(decimal: savings).doubleValue)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 28) {
                        header

                        if subscriptions.isSubscribed {
                            subscribedBanner
                        }

                        featureList

                        if subscriptions.isLoadingProducts {
                            ProgressView()
                                .tint(Theme.accent)
                                .padding(.top, 12)
                        } else if subscriptions.products.isEmpty {
                            unavailableState
                        } else {
                            pricingOptions
                        }

                        if let error = subscriptions.purchaseError {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }

                        subscribeButton

                        restoreButton

                        Text("Subscriptions auto-renew until cancelled. Manage or cancel anytime in Settings > Apple ID > Subscriptions.")
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)

                        HStack(spacing: 6) {
                            Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                                .underline()
                            Text("·")
                            Link("Privacy Policy", destination: URL(string: "https://os281411-ops.github.io/Quotidian_app/privacy-policy.html")!)
                                .underline()
                        }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Not Now") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .toolbarBackground(Theme.background, for: .navigationBar)
        }
        .presentationBackground(Theme.background)
        .task {
            if subscriptions.products.isEmpty {
                await subscriptions.loadProducts()
            }
            if selectedProductID == nil {
                selectedProductID = annual?.id ?? monthly?.id
            }
        }
        .onChange(of: subscriptions.isSubscribed) { _, subscribed in
            if subscribed { dismiss() }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 32))
                .foregroundStyle(Theme.accent)
            Text(trigger.headline)
                .font(Theme.Font.serif(26, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
            Text(trigger.message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 12)
    }

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 14) {
            featureRow("books.vertical.fill", "Start your own book clubs")
            featureRow("lock.fill", "Join private clubs with an invite")
            featureRow("infinity", "Unlimited saves in your Library")
            featureRow("apps.iphone", "Home screen widget with today's quote")
            featureRow("square.and.arrow.up", "Shareable, styled quote cards")
            featureRow("flame.fill", "A monthly streak freeze")
            featureRow("paintpalette.fill", "Curated colour themes")
            featureRow("bell.badge.fill", "A second daily reminder")
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.divider, lineWidth: 1))
    }

    private func featureRow(_ systemImage: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 16))
                .foregroundStyle(Theme.accent)
                .frame(width: 22)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
            Spacer()
        }
    }

    private var unavailableState: some View {
        VStack(spacing: 12) {
            Text("Subscription options couldn't be loaded.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button {
                Task { await subscriptions.loadProducts() }
            } label: {
                Text("Try Again")
                    .font(.subheadline.weight(.bold))
                    .trackedCaps(1.5)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(Capsule().stroke(Theme.accent, lineWidth: 1.5))
                    .foregroundStyle(Theme.accent)
            }
        }
    }

    private var pricingOptions: some View {
        VStack(spacing: 12) {
            if let annual {
                pricingRow(
                    product: annual,
                    periodLabel: "per year",
                    badge: annualSavingsPercent.map { "Save \($0)%" }
                )
            }
            if let monthly {
                pricingRow(product: monthly, periodLabel: "per month", badge: nil)
            }
        }
    }

    private func pricingRow(product: Product, periodLabel: String, badge: String?) -> some View {
        let isSelected = selectedProductID == product.id
        return Button {
            selectedProductID = product.id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(product.displayName.isEmpty ? product.displayPrice : product.displayName)
                            .font(Theme.Font.serif(17, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.bold))
                                .trackedCaps(0.5)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Theme.accent))
                                .foregroundStyle(Theme.background)
                        }
                    }
                    Text("\(product.displayPrice) \(periodLabel)")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? Theme.accent : Theme.textSecondary)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Theme.accent : Theme.divider, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var subscribeButton: some View {
        Button {
            guard let selectedProduct else { return }
            isPurchasing = true
            Task {
                await subscriptions.purchase(selectedProduct)
                isPurchasing = false
            }
        } label: {
            HStack {
                if isPurchasing {
                    ProgressView().tint(Theme.background)
                } else {
                    Text(subscriptions.isSubscribed ? "Switch Plan" : "Subscribe")
                        .font(.subheadline.weight(.bold))
                        .trackedCaps(1.5)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().fill(Theme.accent))
            .foregroundStyle(Theme.background)
        }
        .disabled(selectedProduct == nil || isPurchasing)
        .opacity(selectedProduct == nil ? 0.5 : 1)
    }

    /// Shown when the paywall is opened by someone who already has Premium.
    private var subscribedBanner: some View {
        VStack(spacing: 10) {
            Label("You have Quotidian Premium", systemImage: "checkmark.seal.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
            Button {
                showManageSubscription = true
            } label: {
                Text("Manage Subscription")
                    .font(.caption.weight(.bold))
                    .trackedCaps(1.2)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().stroke(Theme.accent, lineWidth: 1.5))
                    .foregroundStyle(Theme.accent)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface))
        .manageSubscriptionsSheet(isPresented: $showManageSubscription)
    }

    private var restoreButton: some View {
        Button {
            Task { await subscriptions.restorePurchases() }
        } label: {
            Text("Restore Purchases")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

#Preview {
    PaywallView(trigger: .saveLimit)
        .environmentObject(SubscriptionManager())
}
