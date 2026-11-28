//
//  MigrationPlan.swift
//  Moodlet
//
//  SwiftData migration plan for schema evolution
//

import Foundation
import SwiftData

enum MoodletMigrationPlan: SchemaMigrationPlan {
    // List schemas in order from oldest to newest
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self]
    }

    // Define migration stages between versions
    static var stages: [MigrationStage] {
        [migrateV1toV2, migrateV2toV3]
    }

    // MARK: - V1 to V2 Migration
    // Adding reviewedWeekStartDates to UserProfile
    // This is a lightweight migration (adding a new property with default value)

    static let migrateV1toV2 = MigrationStage.lightweight(
        fromVersion: SchemaV1.self,
        toVersion: SchemaV2.self
    )

    // MARK: - V2 to V3 Migration
    // Drops UserProfile.isPremium / premiumExpirationDate (never set; StoreKit
    // is the only source of premium) and adds the MoodExperiment model.
    // Removing properties and adding a model are both lightweight.

    static let migrateV2toV3 = MigrationStage.lightweight(
        fromVersion: SchemaV2.self,
        toVersion: SchemaV3.self
    )

    // Note: For complex migrations that need data transformation, use:
    //
    // static let migrateV1toV2 = MigrationStage.custom(
    //     fromVersion: SchemaV1.self,
    //     toVersion: SchemaV2.self,
    //     willMigrate: { context in
    //         // Pre-migration logic
    //     },
    //     didMigrate: { context in
    //         // Post-migration logic (e.g., populate new fields)
    //     }
    // )
}
