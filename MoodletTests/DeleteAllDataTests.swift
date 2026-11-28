//
//  DeleteAllDataTests.swift
//  MoodletTests
//

import XCTest
import SwiftData
@testable import Moodlet

@MainActor
final class DeleteAllDataTests: XCTestCase {
    // async on purpose: releasing an app (MainActor-isolated) class from a
    // synchronous test method aborts in the Swift runtime's isolated-deinit
    // path in the test host ("pointer being freed was not allocated").
    func testDeleteAllDataRemovesEveryUserRecordAndResetsToFreshInstall() async throws {
        let schema = Schema(versionedSchema: SchemaV3.self)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)]
        )
        let context = container.mainContext

        let profile = UserProfile()
        profile.totalPoints = 30
        profile.onboardingCompleted = true
        context.insert(profile)
        context.insert(Companion(name: "Miso", species: .cat, pronouns: .they, baseColor: "default"))
        context.insert(MoodEntry(mood: .happy, note: "private journal text", activityTags: ["outdoors"]))
        let experiment = MoodExperiment(title: "Walk after lunch", lengthDays: 7)
        experiment.setAnswer(true, for: Date())
        context.insert(experiment)
        ShopSyncService().syncCatalog(context: context)
        try context.save()

        let service = DataService()
        service.configure(with: context)
        try service.deleteAllData()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<MoodEntry>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<MoodExperiment>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Companion>()), 0)

        // A single fresh profile, as on first launch, so onboarding can run.
        let profiles = try context.fetch(FetchDescriptor<UserProfile>())
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(profiles.first?.totalPoints, 0)
        XCTAssertEqual(profiles.first?.onboardingCompleted, false)
        XCTAssertGreaterThan(try context.fetchCount(FetchDescriptor<Accessory>()), 0, "shop catalogue re-synced")
    }
}
