//
//  SchemaVersions.swift
//  Moodlet
//
//  SwiftData versioned schemas for migration support
//

import Foundation
import SwiftData
import SwiftUI

// MARK: - Schema V1 (Initial Release)

enum SchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [UserProfile.self, Companion.self, MoodEntry.self, Accessory.self, Background.self]
    }

    @Model
    final class UserProfile {
        @Attribute(.unique) var id: UUID
        var totalPoints: Int
        var currentStreak: Int
        var longestStreak: Int
        var lastLogDate: Date?
        var streakGraceUsed: Bool
        var onboardingCompleted: Bool
        var onboardingStep: Int
        var notificationTimes: [Date]
        var notificationsEnabled: Bool
        var isPremium: Bool
        var premiumExpirationDate: Date?
        var unlockedAccessoryIDs: [UUID]
        var unlockedBackgroundIDs: [UUID]
        var unlockedSpecies: [String]
        var earnedBadges: [String: Date]
        var selectedEmotionIds: [String]
        var selectedActivityIds: [String]
        var selectedPeopleIds: [String]
        var customActivitiesData: Data?
        var customPeopleData: Data?

        init() {
            self.id = UUID()
            self.totalPoints = 0
            self.currentStreak = 0
            self.longestStreak = 0
            self.lastLogDate = nil
            self.streakGraceUsed = false
            self.onboardingCompleted = false
            self.onboardingStep = 0
            self.notificationTimes = []
            self.notificationsEnabled = false
            self.isPremium = false
            self.premiumExpirationDate = nil
            self.unlockedAccessoryIDs = []
            self.unlockedBackgroundIDs = []
            self.unlockedSpecies = [CompanionSpecies.cat.rawValue]
            self.earnedBadges = [:]
            self.selectedEmotionIds = []
            self.selectedActivityIds = []
            self.selectedPeopleIds = []
            self.customActivitiesData = nil
            self.customPeopleData = nil
        }
    }

    @Model
    final class Companion {
        @Attribute(.unique) var id: UUID
        var name: String
        var species: CompanionSpecies
        var pronouns: Pronouns
        var baseColor: String
        var createdAt: Date
        @Relationship(deleteRule: .nullify) var equippedAccessories: [Accessory]
        @Relationship(deleteRule: .nullify) var equippedBackground: Background?

        init(name: String, species: CompanionSpecies, pronouns: Pronouns, baseColor: String) {
            self.id = UUID()
            self.name = name
            self.species = species
            self.pronouns = pronouns
            self.baseColor = baseColor
            self.createdAt = Date()
            self.equippedAccessories = []
            self.equippedBackground = nil
        }
    }

    @Model
    final class MoodEntry {
        @Attribute(.unique) var id: UUID
        var mood: Mood
        var emotionId: String?
        var timestamp: Date
        var note: String?
        var activityTags: [String]
        var peopleTags: [String]
        var earnedPoints: Bool

        init(mood: Mood, emotionId: String? = nil, note: String? = nil, activityTags: [String] = [], peopleTags: [String] = [], earnedPoints: Bool = false) {
            self.id = UUID()
            self.mood = mood
            self.emotionId = emotionId
            self.timestamp = Date()
            self.note = note
            self.activityTags = activityTags
            self.peopleTags = peopleTags
            self.earnedPoints = earnedPoints
        }
    }

    @Model
    final class Accessory {
        @Attribute(.unique) var id: UUID
        var name: String
        var imageName: String
        var category: AccessoryCategory
        var price: Int
        var isPremiumOnly: Bool
        var requiredStreakMilestone: Int?

        init(name: String, imageName: String, category: AccessoryCategory, price: Int, isPremiumOnly: Bool = false, requiredStreakMilestone: Int? = nil) {
            self.id = UUID()
            self.name = name
            self.imageName = imageName
            self.category = category
            self.price = price
            self.isPremiumOnly = isPremiumOnly
            self.requiredStreakMilestone = requiredStreakMilestone
        }
    }

    @Model
    final class Background {
        @Attribute(.unique) var id: UUID
        var name: String
        var imageName: String
        var price: Int
        var isPremiumOnly: Bool
        var requiredStreakMilestone: Int?

        init(name: String, imageName: String, price: Int, isPremiumOnly: Bool = false, requiredStreakMilestone: Int? = nil) {
            self.id = UUID()
            self.name = name
            self.imageName = imageName
            self.price = price
            self.isPremiumOnly = isPremiumOnly
            self.requiredStreakMilestone = requiredStreakMilestone
        }
    }
}

// MARK: - Schema V2 (Added Weekly Reviews)

enum SchemaV2: VersionedSchema {
    static var versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [UserProfile.self, Companion.self, MoodEntry.self, Accessory.self, Background.self]
    }

    @Model
    final class UserProfile {
        @Attribute(.unique) var id: UUID
        var totalPoints: Int
        var currentStreak: Int
        var longestStreak: Int
        var lastLogDate: Date?
        var streakGraceUsed: Bool
        var onboardingCompleted: Bool
        var onboardingStep: Int
        var notificationTimes: [Date]
        var notificationsEnabled: Bool
        var isPremium: Bool
        var premiumExpirationDate: Date?
        var unlockedAccessoryIDs: [UUID]
        var unlockedBackgroundIDs: [UUID]
        var unlockedSpecies: [String]
        var earnedBadges: [String: Date]
        var reviewedWeekStartDates: [Date]  // NEW in V2
        var selectedEmotionIds: [String]
        var selectedActivityIds: [String]
        var selectedPeopleIds: [String]
        var customActivitiesData: Data?
        var customPeopleData: Data?

        init() {
            self.id = UUID()
            self.totalPoints = 0
            self.currentStreak = 0
            self.longestStreak = 0
            self.lastLogDate = nil
            self.streakGraceUsed = false
            self.onboardingCompleted = false
            self.onboardingStep = 0
            self.notificationTimes = []
            self.notificationsEnabled = false
            self.isPremium = false
            self.premiumExpirationDate = nil
            self.unlockedAccessoryIDs = []
            self.unlockedBackgroundIDs = []
            self.unlockedSpecies = [CompanionSpecies.cat.rawValue]
            self.earnedBadges = [:]
            self.reviewedWeekStartDates = []
            self.selectedEmotionIds = []
            self.selectedActivityIds = []
            self.selectedPeopleIds = []
            self.customActivitiesData = nil
            self.customPeopleData = nil
        }
    }

    @Model
    final class Companion {
        @Attribute(.unique) var id: UUID
        var name: String
        var species: CompanionSpecies
        var pronouns: Pronouns
        var baseColor: String
        var createdAt: Date
        @Relationship(deleteRule: .nullify) var equippedAccessories: [Accessory]
        @Relationship(deleteRule: .nullify) var equippedBackground: Background?

        init(name: String, species: CompanionSpecies, pronouns: Pronouns, baseColor: String) {
            self.id = UUID()
            self.name = name
            self.species = species
            self.pronouns = pronouns
            self.baseColor = baseColor
            self.createdAt = Date()
            self.equippedAccessories = []
            self.equippedBackground = nil
        }
    }

    @Model
    final class MoodEntry {
        @Attribute(.unique) var id: UUID
        var mood: Mood
        var emotionId: String?
        var timestamp: Date
        var note: String?
        var activityTags: [String]
        var peopleTags: [String]
        var earnedPoints: Bool

        init(mood: Mood, emotionId: String? = nil, note: String? = nil, activityTags: [String] = [], peopleTags: [String] = [], earnedPoints: Bool = false) {
            self.id = UUID()
            self.mood = mood
            self.emotionId = emotionId
            self.timestamp = Date()
            self.note = note
            self.activityTags = activityTags
            self.peopleTags = peopleTags
            self.earnedPoints = earnedPoints
        }
    }

    @Model
    final class Accessory {
        @Attribute(.unique) var id: UUID
        var name: String
        var imageName: String
        var category: AccessoryCategory
        var price: Int
        var isPremiumOnly: Bool
        var requiredStreakMilestone: Int?

        init(name: String, imageName: String, category: AccessoryCategory, price: Int, isPremiumOnly: Bool = false, requiredStreakMilestone: Int? = nil) {
            self.id = UUID()
            self.name = name
            self.imageName = imageName
            self.category = category
            self.price = price
            self.isPremiumOnly = isPremiumOnly
            self.requiredStreakMilestone = requiredStreakMilestone
        }
    }

    @Model
    final class Background {
        @Attribute(.unique) var id: UUID
        var name: String
        var imageName: String
        var price: Int
        var isPremiumOnly: Bool
        var requiredStreakMilestone: Int?

        init(name: String, imageName: String, price: Int, isPremiumOnly: Bool = false, requiredStreakMilestone: Int? = nil) {
            self.id = UUID()
            self.name = name
            self.imageName = imageName
            self.price = price
            self.isPremiumOnly = isPremiumOnly
            self.requiredStreakMilestone = requiredStreakMilestone
        }
    }
}

// MARK: - Schema V3 (current)
// Removes the unused UserProfile.isPremium / premiumExpirationDate (StoreKit is
// the only source of premium) and adds MoodExperiment.
//
// The CURRENT version must list the app's real top-level model classes, not
// nested copies. If it lists nested copies, SwiftData registers those classes
// and every fetch of the top-level type crashes with "Failed to cast model".
// (V2 did this and crashed on a fresh install.) Older versions keep frozen
// nested copies for migration. When you add SchemaV4: first paste full copies
// of today's top-level models into this enum and point `models` at them, then
// change the top-level classes and make SchemaV4 list the top-level classes.

enum SchemaV3: VersionedSchema {
    static var versionIdentifier = Schema.Version(3, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            Moodlet.UserProfile.self,
            Moodlet.Companion.self,
            Moodlet.MoodEntry.self,
            Moodlet.Accessory.self,
            Moodlet.Background.self,
            Moodlet.MoodExperiment.self
        ]
    }
}
