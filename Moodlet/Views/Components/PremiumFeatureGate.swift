//
//  PremiumFeatureGate.swift
//  Moodlet
//
//  Premium gating and the paywall.
//
//  Paywall rules (App Review 2.3.1 / 3.1.2, studio CLAUDE.md):
//  - list only features that exist in the app (see `PremiumOffer.features`)
//  - show price, billing period and auto-renewal for each subscription
//  - only mention a free trial when the product actually has one and the
//    user is eligible; the length is read from the introductory offer
//  - link Terms of Use and Privacy Policy, and offer Restore Purchases
//

import SwiftUI
import StoreKit

// MARK: - What Premium Includes

enum PremiumOffer {
    struct Feature: Identifiable {
        let icon: String
        let title: String
        let detail: String
        var id: String { title }
    }

    /// Keep this list to features that are in the app today.
    static let features: [Feature] = [
        Feature(
            icon: "flask.fill",
            title: "Mood experiments",
            detail: "Pick one small change, try it for 7 or 14 days, and see how your mood compared on days you did it and days you didn't."
        ),
        Feature(
            icon: "lightbulb.fill",
            title: "Ideas from your own logs",
            detail: "See which activities and people have tended to show up on your better-mood days, to choose what to try next."
        )
    ]
}

// MARK: - Premium Feature Check

struct PremiumFeatureGate<PremiumContent: View, FreeContent: View>: View {
    private var storeManager = StoreKitManager.shared

    let premiumContent: () -> PremiumContent
    let freeContent: () -> FreeContent

    init(
        @ViewBuilder premium: @escaping () -> PremiumContent,
        @ViewBuilder free: @escaping () -> FreeContent
    ) {
        self.premiumContent = premium
        self.freeContent = free
    }

    var body: some View {
        if storeManager.isPremium {
            premiumContent()
        } else {
            freeContent()
        }
    }
}

// MARK: - Premium Lock Overlay

struct PremiumLockOverlay: View {
    let featureName: String
    let onUpgrade: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill")
                .font(.system(size: 32))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.moodletPrimary, .moodletAccent],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("Premium Feature")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.moodletTextPrimary)

            Text("\(featureName) is part of Moodlet Premium")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Color.moodletTextSecondary)
                .multilineTextAlignment(.center)

            Button(action: onUpgrade) {
                Text("See Premium")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.moodletPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(24)
        .background(Color.moodletSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - View Modifier for Premium Gating

struct PremiumGatedModifier: ViewModifier {
    private var storeManager = StoreKitManager.shared
    @State private var showingUpgradeSheet: Bool = false

    let featureName: String
    let requiresPremium: Bool

    init(featureName: String, requiresPremium: Bool) {
        self.featureName = featureName
        self.requiresPremium = requiresPremium
    }

    func body(content: Content) -> some View {
        Group {
            if requiresPremium && !storeManager.isPremium {
                content
                    .disabled(true)
                    .overlay {
                        Color.moodletBackground.opacity(0.8)
                            .ignoresSafeArea()
                    }
                    .overlay {
                        PremiumLockOverlay(featureName: featureName) {
                            showingUpgradeSheet = true
                        }
                    }
            } else {
                content
            }
        }
        .sheet(isPresented: $showingUpgradeSheet) {
            UpgradeSheet()
        }
    }
}

extension View {
    func premiumGated(featureName: String, requiresPremium: Bool = true) -> some View {
        modifier(PremiumGatedModifier(featureName: featureName, requiresPremium: requiresPremium))
    }
}

// MARK: - Features List

struct PremiumFeatureList: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(PremiumOffer.features) { feature in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: feature.icon)
                        .font(.system(size: 18))
                        .foregroundStyle(Color.moodletPrimary)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(feature.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.moodletTextPrimary)
                        Text(feature.detail)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.moodletTextSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Text("Logging, journaling, insights and export stay free.")
                .font(.footnote)
                .foregroundStyle(Color.moodletTextTertiary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.moodletSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Product Display Helpers

enum PaywallText {
    /// "7-day", "1-month", ... from a subscription period.
    static func lengthText(_ period: Product.SubscriptionPeriod) -> String {
        switch period.unit {
        case .day: return "\(period.value)-day"
        case .week: return "\(period.value * 7)-day"
        case .month: return "\(period.value)-month"
        case .year: return "\(period.value)-year"
        @unknown default: return "\(period.value)-period"
        }
    }

    /// "7 days", "1 month", ... for sentences.
    static func durationPhrase(_ period: Product.SubscriptionPeriod) -> String {
        let (count, unit): (Int, String)
        switch period.unit {
        case .day: (count, unit) = (period.value, "day")
        case .week: (count, unit) = (period.value * 7, "day")
        case .month: (count, unit) = (period.value, "month")
        case .year: (count, unit) = (period.value, "year")
        @unknown default: (count, unit) = (period.value, "period")
        }
        return count == 1 ? "1 \(unit)" : "\(count) \(unit)s"
    }

    /// "month", "year", "3 months" ...
    static func periodNoun(_ period: Product.SubscriptionPeriod) -> String {
        let unit: String
        switch period.unit {
        case .day: unit = "day"
        case .week: unit = "week"
        case .month: unit = "month"
        case .year: unit = "year"
        @unknown default: unit = "period"
        }
        return period.value == 1 ? unit : "\(period.value) \(unit)s"
    }

    /// Free-trial length if the product has a free-trial introductory offer.
    static func freeTrialLength(for product: Product) -> String? {
        guard let offer = product.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return nil }
        return lengthText(offer.period)
    }

    /// "$9.99 / year" or "$19.99 one time".
    static func priceLine(for product: Product) -> String {
        if let subscription = product.subscription {
            return "\(product.displayPrice) / \(periodNoun(subscription.subscriptionPeriod))"
        }
        return "\(product.displayPrice) one time"
    }

    static func title(for product: Product) -> String {
        StoreProduct(rawValue: product.id)?.displayName ?? product.displayName
    }
}

// MARK: - Purchase Section (plans, button, disclosures, links)

/// The part of every paywall that sells: plan picker, purchase button,
/// subscription disclosure, Restore, Terms and Privacy.
struct PaywallPurchaseSection: View {
    var onPurchased: () -> Void = {}

    private var storeManager = StoreKitManager.shared
    @State private var selectedProductId: String?
    @State private var trialEligibleIDs: Set<String> = []
    @State private var isPurchasing = false
    @State private var showError = false
    @State private var errorMessage = ""

    init(onPurchased: @escaping () -> Void = {}) {
        self.onPurchased = onPurchased
    }

    private var selectedProduct: Product? {
        storeManager.products.first { $0.id == selectedProductId }
    }

    /// Trial length to advertise for a product, only if the user can get it.
    private func eligibleTrial(for product: Product) -> String? {
        guard trialEligibleIDs.contains(product.id) else { return nil }
        return PaywallText.freeTrialLength(for: product)
    }

    var body: some View {
        VStack(spacing: 16) {
            if storeManager.products.isEmpty {
                productsUnavailable
            } else {
                VStack(spacing: 12) {
                    ForEach(storeManager.products, id: \.id) { product in
                        UpgradePlanOption(
                            product: product,
                            isSelected: selectedProductId == product.id,
                            badge: badge(for: product),
                            trialText: eligibleTrial(for: product).map { "\($0) free trial" },
                            onTap: { selectedProductId = product.id }
                        )
                    }
                }

                Button(action: purchase) {
                    HStack {
                        if isPurchasing {
                            ProgressView().tint(.white)
                        } else {
                            Text(buttonTitle)
                                .font(.headline)
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.moodletPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .disabled(selectedProduct == nil || isPurchasing)

                if let product = selectedProduct {
                    Text(disclosure(for: product))
                        .font(.caption)
                        .foregroundStyle(Color.moodletTextSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button("Restore Purchases") {
                Task {
                    await storeManager.restorePurchases()
                    if storeManager.isPremium {
                        onPurchased()
                    }
                }
            }
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(Color.moodletPrimary)

            HStack(spacing: 16) {
                Link("Terms of Use", destination: AppLinks.terms)
                Text("·").foregroundStyle(Color.moodletTextTertiary)
                Link("Privacy Policy", destination: AppLinks.privacy)
            }
            .font(.caption)
            .foregroundStyle(Color.moodletTextSecondary)
        }
        .task(id: storeManager.products.map(\.id)) {
            if selectedProductId == nil {
                selectedProductId = (storeManager.yearlyProduct ?? storeManager.products.first)?.id
            }
            var eligible: Set<String> = []
            for product in storeManager.products {
                if let subscription = product.subscription,
                   await subscription.isEligibleForIntroOffer {
                    eligible.insert(product.id)
                }
            }
            trialEligibleIDs = eligible
        }
        .alert("Purchase didn't go through", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private var productsUnavailable: some View {
        VStack(spacing: 8) {
            if storeManager.isLoading {
                ProgressView()
            } else {
                Text("Prices couldn't be loaded. Check your connection and try again.")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextSecondary)
                    .multilineTextAlignment(.center)
                Button("Try Again") {
                    Task { await storeManager.loadProducts() }
                }
                .font(.subheadline.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
    }

    private func badge(for product: Product) -> String? {
        guard product.id == StoreProduct.premiumYearly.rawValue,
              let monthly = storeManager.monthlyProduct else { return nil }
        let percent = storeManager.savingsPercentage(yearly: product, monthly: monthly)
        return percent > 0 ? "Save \(percent)%" : nil
    }

    private var buttonTitle: String {
        guard let product = selectedProduct else { return "Continue" }
        if let trial = eligibleTrial(for: product) {
            return "Start \(trial) free trial"
        }
        return product.subscription == nil ? "Unlock forever" : "Subscribe"
    }

    private func disclosure(for product: Product) -> String {
        guard let subscription = product.subscription else {
            return "One-time payment of \(product.displayPrice), charged to your Apple Account. Not a subscription; nothing renews."
        }
        let period = PaywallText.periodNoun(subscription.subscriptionPeriod)
        var text = ""
        if eligibleTrial(for: product) != nil,
           let offer = subscription.introductoryOffer {
            text += "Free for \(PaywallText.durationPhrase(offer.period)), then \(product.displayPrice) per \(period). "
        } else {
            text += "\(product.displayPrice) per \(period). "
        }
        text += "Payment is charged to your Apple Account. The subscription renews automatically unless you cancel at least 24 hours before the end of the current period"
        text += eligibleTrial(for: product) == nil ? "." : " or trial."
        text += " Manage or cancel any time in your Apple Account settings."
        return text
    }

    private func purchase() {
        guard let product = selectedProduct else { return }
        Task {
            isPurchasing = true
            defer { isPurchasing = false }
            do {
                _ = try await storeManager.purchase(product)
                if storeManager.isPremium {
                    onPurchased()
                }
            } catch StoreError.userCancelled {
                // Nothing to do
            } catch StoreError.pending {
                errorMessage = "Your purchase is waiting for approval. Premium will unlock once it's approved."
                showError = true
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }
}

// MARK: - Upgrade Plan Option

struct UpgradePlanOption: View {
    let product: Product
    let isSelected: Bool
    let badge: String?
    let trialText: String?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(PaywallText.title(for: product))
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.moodletTextPrimary)

                        if let badge = badge {
                            Text(badge)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.moodletAccent)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                    }

                    Text(PaywallText.priceLine(for: product))
                        .font(.system(size: 14))
                        .foregroundStyle(Color.moodletTextSecondary)

                    if let trialText = trialText {
                        Text(trialText)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.moodletPrimary)
                    } else if product.subscription == nil {
                        Text("Pay once, keep it")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.moodletTextTertiary)
                    }
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(isSelected ? Color.moodletPrimary : Color.moodletTextTertiary, lineWidth: 2)
                        .frame(width: 22, height: 22)

                    if isSelected {
                        Circle()
                            .fill(Color.moodletPrimary)
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .padding(16)
            .background(isSelected ? Color.moodletPrimary.opacity(0.1) : Color.moodletSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.moodletPrimary : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Upgrade Sheet

struct UpgradeSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        Image(systemName: "flask.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(Color.moodletPrimary)

                        Text("Moodlet Premium")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(Color.moodletTextPrimary)

                        Text("Find out what changes your mood, one small experiment at a time.")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.moodletTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)

                    PremiumFeatureList()

                    PaywallPurchaseSection(onPurchased: { dismiss() })
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Color.moodletBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(Color.moodletTextSecondary)
                }
            }
        }
    }
}

// MARK: - Onboarding Premium Upsell

struct OnboardingPremiumUpsell: View {
    let onComplete: () -> Void

    init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "flask.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Color.moodletPrimary)

                    Text("Want to dig deeper?")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.moodletTextPrimary)

                    Text("Everything you need to check in is free. Premium adds mood experiments.")
                        .font(.subheadline)
                        .foregroundStyle(Color.moodletTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 24)

                PremiumFeatureList()

                // Make skipping as easy to find as buying
                Button("Not now") {
                    onComplete()
                }
                .font(.headline)
                .foregroundStyle(Color.moodletTextPrimary)

                PaywallPurchaseSection(onPurchased: onComplete)
            }
            .padding()
        }
    }
}

// MARK: - Preview

#Preview("Upgrade Sheet") {
    UpgradeSheet()
}

#Preview("Onboarding Upsell") {
    OnboardingPremiumUpsell(onComplete: {})
        .background(Color.moodletBackground)
}
