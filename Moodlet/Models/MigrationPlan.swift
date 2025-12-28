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
        [SchemaV1.self, SchemaV2.self]
    }

    // Define migration stages between versions
    static var stages: [MigrationStage] {
        [migrateV1toV2]
    }

    // MARK: - V1 to V2 Migration
    // Adding reviewedWeekStartDates to UserProfile
    // This is a lightweight migration (adding a new property with default value)

    static let migrateV1toV2 = MigrationStage.lightweight(
        fromVersion: SchemaV1.self,
        toVersion: SchemaV2.self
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
