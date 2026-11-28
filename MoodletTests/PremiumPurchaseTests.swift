//
//  PremiumPurchaseTests.swift
//  MoodletTests
//
//  Buys each product in the local StoreKit test environment (Moodlet.storekit)
//  and checks that StoreKitManager.shared, the object every premium gate in
//  the app reads, reports premium afterwards.
//

import XCTest
import StoreKit
import StoreKitTest
@testable import Moodlet

@MainActor
final class PremiumPurchaseTests: XCTestCase {
    private var session: SKTestSession!
    private var manager: StoreKitManager { StoreKitManager.shared }

    override func setUp() async throws {
        let configURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Moodlet.storekit")
        session = try SKTestSession(contentsOf: configURL)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        session.storefront = "USA"

        await manager.loadProducts()
        await manager.updateSubscriptionStatus()
    }

    override func tearDown() async throws {
        session.clearTransactions()
        await manager.updateSubscriptionStatus()
        session = nil
    }

    // MARK: - Catalogue

    func testAllThreeProductsLoadWithOwnerPricing() throws {
        XCTAssertEqual(manager.products.map(\.id), [
            "com.moodlet.premium.yearly",
            "com.moodlet.premium.monthly",
            "com.moodlet.premium.lifetime"
        ])

        let monthly = try XCTUnwrap(manager.monthlyProduct)
        let yearly = try XCTUnwrap(manager.yearlyProduct)
        let lifetime = try XCTUnwrap(manager.lifetimeProduct)

        XCTAssertEqual(monthly.price, Decimal(string: "1.99"))
        XCTAssertEqual(yearly.price, Decimal(string: "9.99"))
        XCTAssertEqual(lifetime.price, Decimal(string: "19.99"))

        XCTAssertEqual(monthly.type, .autoRenewable)
        XCTAssertEqual(yearly.type, .autoRenewable)
        XCTAssertEqual(lifetime.type, .nonConsumable)
        XCTAssertNil(lifetime.subscription)
    }

    func testSubscriptionsHaveSevenDayFreeTrialReadFromProduct() throws {
        for product in [manager.monthlyProduct, manager.yearlyProduct] {
            let product = try XCTUnwrap(product)
            XCTAssertEqual(PaywallText.freeTrialLength(for: product), "7-day", product.id)
        }
        XCTAssertNil(PaywallText.freeTrialLength(for: try XCTUnwrap(manager.lifetimeProduct)))
    }

    func testPriceLines() throws {
        XCTAssertEqual(PaywallText.priceLine(for: try XCTUnwrap(manager.monthlyProduct)), "$1.99 / month")
        XCTAssertEqual(PaywallText.priceLine(for: try XCTUnwrap(manager.yearlyProduct)), "$9.99 / year")
        XCTAssertEqual(PaywallText.priceLine(for: try XCTUnwrap(manager.lifetimeProduct)), "$19.99 one time")
    }

    // MARK: - Purchases unlock premium

    func testNotPremiumBeforePurchase() {
        XCTAssertFalse(manager.isPremium)
    }

    func testBuyingMonthlyUnlocksPremium() async throws {
        try await assertPurchaseUnlocksPremium(.premiumMonthly)
        XCTAssertFalse(manager.hasLifetimeUnlock)
    }

    func testBuyingYearlyUnlocksPremium() async throws {
        try await assertPurchaseUnlocksPremium(.premiumYearly)
        XCTAssertFalse(manager.hasLifetimeUnlock)
    }

    func testBuyingLifetimeUnlocksPremium() async throws {
        try await assertPurchaseUnlocksPremium(.premiumLifetime)
        XCTAssertTrue(manager.hasLifetimeUnlock)
        XCTAssertEqual(manager.statusDescription, "Premium Lifetime")
    }

    // MARK: - Losing premium

    func testExpiredSubscriptionLocksPremiumAgain() async throws {
        try await assertPurchaseUnlocksPremium(.premiumMonthly)
        try session.expireSubscription(productIdentifier: StoreProduct.premiumMonthly.rawValue)
        let locked = await waitUntilNotPremium()
        XCTAssertTrue(locked, "still premium 10s after the subscription expired")
    }

    func testRefundedLifetimeLocksPremiumAgain() async throws {
        try await assertPurchaseUnlocksPremium(.premiumLifetime)
        let transaction = try XCTUnwrap(session.allTransactions().first {
            $0.productIdentifier == StoreProduct.premiumLifetime.rawValue
        })
        try session.refundTransaction(identifier: transaction.identifier)
        let locked = await waitUntilNotPremium()
        XCTAssertTrue(locked, "still premium 10s after the lifetime unlock was refunded")
    }

    // MARK: - Helpers

    /// StoreKit's test environment applies expiries and refunds asynchronously,
    /// so re-check entitlements for a few seconds before giving up.
    private func waitUntilNotPremium(timeout: TimeInterval = 10) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            await manager.updateSubscriptionStatus()
            if !manager.isPremium { return true }
            try? await Task.sleep(for: .milliseconds(250))
        }
        return false
    }

    private func assertPurchaseUnlocksPremium(
        _ storeProduct: StoreProduct,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        XCTAssertFalse(manager.isPremium, "premium before buying \(storeProduct.rawValue)", file: file, line: line)
        let product = try XCTUnwrap(manager.product(for: storeProduct), file: file, line: line)
        let transaction = try await manager.purchase(product)
        XCTAssertEqual(transaction?.productID, storeProduct.rawValue, file: file, line: line)
        XCTAssertTrue(manager.isPremium, "not premium after buying \(storeProduct.rawValue)", file: file, line: line)
        XCTAssertTrue(manager.purchasedProductIDs.contains(storeProduct.rawValue), file: file, line: line)
    }
}
