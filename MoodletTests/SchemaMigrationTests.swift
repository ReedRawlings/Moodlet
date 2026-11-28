//
//  SchemaMigrationTests.swift
//  MoodletTests
//

import XCTest
import SwiftData
@testable import Moodlet

@MainActor
final class SchemaMigrationTests: XCTestCase {
    private var storeURL: URL!

    override func setUp() {
        storeURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("migration-\(UUID().uuidString).store")
    }

    override func tearDown() {
        let dir = storeURL.deletingLastPathComponent()
        let name = storeURL.lastPathComponent
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: dir.appendingPathComponent(name + suffix))
        }
    }

    /// The live container set-up the app uses can fetch the top-level models
    /// (this crashed with "Failed to cast model" before SchemaV3 listed them).
    func testCurrentSchemaFetchesTopLevelModels() throws {
        let container = try makeCurrentContainer()
        let context = container.mainContext
        context.insert(UserProfile())
        context.insert(MoodExperiment(title: "Walk", lengthDays: 7))
        try context.save()

        XCTAssertEqual(try context.fetch(FetchDescriptor<UserProfile>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<MoodExperiment>()).first?.title, "Walk")
    }

    /// Data written by a V2 build survives the move to V3.
    func testV2StoreMigratesToV3() throws {
        do {
            let v2 = try ModelContainer(
                for: Schema(versionedSchema: SchemaV2.self),
                configurations: [ModelConfiguration(schema: Schema(versionedSchema: SchemaV2.self), url: storeURL, cloudKitDatabase: .none)]
            )
            let profile = SchemaV2.UserProfile()
            profile.totalPoints = 42
            v2.mainContext.insert(profile)
            v2.mainContext.insert(SchemaV2.MoodEntry(mood: .happy, activityTags: ["outdoors"]))
            try v2.mainContext.save()
        }

        let container = try makeCurrentContainer()
        let profiles = try container.mainContext.fetch(FetchDescriptor<UserProfile>())
        XCTAssertEqual(profiles.first?.totalPoints, 42)
        XCTAssertEqual(try container.mainContext.fetch(FetchDescriptor<MoodEntry>()).first?.activityTags, ["outdoors"])
        XCTAssertEqual(try container.mainContext.fetch(FetchDescriptor<MoodExperiment>()).count, 0)
    }

    private func makeCurrentContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV3.self)
        return try ModelContainer(
            for: schema,
            migrationPlan: MoodletMigrationPlan.self,
            configurations: [ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)]
        )
    }
}
