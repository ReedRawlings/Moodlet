# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Studio-wide brand, approval and publishing rules live in the parent folder's CLAUDE.md (`../../CLAUDE.md`). Follow those; they are not repeated here. Roadmap and ship blockers: `ROADMAP.md`.

## Project Overview

Moodlet is an iOS mood-tracking and journaling app with a stylized animal companion that reflects the user's emotional patterns. It rewards self-awareness (checking in, adding context, reflecting), not productivity. Built with **SwiftUI + SwiftData**, targeting **iOS 26.1+**, with CloudKit sync configured in code (see Gotchas: it is not actually active yet).

- **Audience:** adults who want a gentle, low-pressure daily mood check-in; positioned against Finch (companion/cute) and Daylio (mood + activities). Not a clinical tool.
- **Monetization:** freemium. Core logging, journaling, basic insights and export are free forever (PRD principle: "never gate core mental health functionality"). Premium is the "what changes your mood" experiments feature (`Views/Experiments/`), sold as `com.moodlet.premium.monthly` ($1.99, 7-day free trial), `com.moodlet.premium.yearly` ($9.99, 7-day free trial) or the non-consumable `com.moodlet.premium.lifetime` ($19.99). Owner decision 2026-11-27; this replaces the PRD's $4.99/$29.99/$79.99. Premium does not unlock species or cosmetics. In-app currency ("points") is earned only by logging; it is never sold. No ads, ever.
- **Successor of `../moodly`** (Nov 2025 scaffold, retired). See `../moodly/ROADMAP.md` for code worth porting (activity-mood correlation math, context-aware journal prompts).

## Store Facts

| Item | Value |
|------|-------|
| Bundle ID | `Future-Selves.Moodlet` |
| Version / build | `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = 1` |
| Min iOS | 26.1 (`IPHONEOS_DEPLOYMENT_TARGET`) |
| Devices | iPhone + iPad (`TARGETED_DEVICE_FAMILY = 1,2`); iPhone allows portrait + landscape |
| Team | `6N75SAQ2KX`, automatic signing |
| Info.plist | Generated (`GENERATE_INFOPLIST_FILE = YES`); no custom keys beyond scene/launch screen/orientations |
| Entitlements | **None** (no `.entitlements` file, no iCloud/CloudKit, no push) |
| PrivacyInfo.xcprivacy | `Moodlet/PrivacyInfo.xcprivacy`: no tracking, no collected data, UserDefaults CA92.1 |
| StoreKit config (`.storekit`) | `Moodlet.storekit` (repo root, outside the app folder so it isn't bundled); the shared scheme's Run action uses it. Products not yet created in App Store Connect (no app record yet) |
| App icon | Single 1024 universal PNG (`Gemini_Generated_Image_….png`); dark/tinted variants empty |
| App Store Connect record / name availability | Unknown — confirm with owner |
| Privacy policy / terms URLs | `https://yourfutureself.is/privacy` and `/terms` (`Utilities/AppLinks.swift`); the pages are drafts on the website's `legal-pages` branch until the owner publishes them |

## Build & Run

Xcode project only (no SPM/CocoaPods, Apple frameworks only). Open `Moodlet.xcodeproj` in Xcode 26.1+.

```bash
# List schemes/destinations (shared "Moodlet" scheme is committed in xcshareddata)
xcodebuild -project Moodlet.xcodeproj -list

# Build (pick any installed iOS 26 simulator, e.g. iPhone 17 / iPhone 16)
xcodebuild -project Moodlet.xcodeproj -scheme Moodlet -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Tests (`MoodletTests/`, unit-test target hosted in the app; shared scheme committed in `xcshareddata`):

```bash
xcodebuild -project Moodlet.xcodeproj -scheme Moodlet -destination 'platform=iOS Simulator,name=iPhone 17' test
```

`PremiumPurchaseTests` buys each product with `SKTestSession` against `Moodlet.storekit`; `MoodExperimentAnalyzerTests` covers the experiment maths and thresholds; `SchemaMigrationTests` opens a V2 store with the current schema; `DeleteAllDataTests` checks "Delete All Data" leaves no user records.

## Architecture

**MVVM-ish with SwiftData**, using `@Observable` (not `ObservableObject`/`@StateObject`). Build setting `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` (everything is main-actor by default) and `SWIFT_APPROACHABLE_CONCURRENCY = YES`; Swift language mode 5.

```
Views (@Query, @Environment(\.modelContext)) → Services (plain classes, mostly stateless) → Models (@Model SwiftData)
```

- **App/** `AppState` (observable UI state, passed via `\.appState` environment; handles notification quick-actions), `DependencyContainer` (singleton service locator, `DependencyContainer.shared`)
- **MoodletApp.swift** builds the `ModelContainer` from `SchemaV3` + `MoodletMigrationPlan`, creates the `UserProfile` if missing, runs `ShopSyncService.syncCatalog` on every launch, creates `StoreKitManager.shared` in `init` (so the transaction listener runs from launch) and re-checks entitlements whenever the scene becomes active. `AppDelegate` is the `UNUserNotificationCenterDelegate`.
- **ContentView** shows `OnboardingView` until `UserProfile.onboardingCompleted` and a `Companion` exists, then `MainTabView` (Home, Insights, Shop, Settings; iOS 26 `Tab` API).
- **Models/** SwiftData `@Model`: `MoodEntry`, `UserProfile`, `Companion`, `Accessory`, `Background`, `MoodExperiment`. Plain types: `Mood`, `CompanionSpecies`, `Pronouns`, `AccessoryCategory`, `Badge` (enum), `EmotionOption`/`ActivityOption`/`PeopleOption` (`CheckInOptions.swift`), `ShopCatalog` (source of truth for shop items), `SchemaVersions.swift`, `MigrationPlan.swift`.
- **Services/** `DataService` (CRUD, purchases with points, equip), `PointsService`, `StreakService`, `BadgeService`, `NotificationService` (scheduled reminders with per-emotion quick-action buttons), `ExportService` (CSV + JSON to temp file), `ShopSyncService` (upserts `ShopCatalog` into SwiftData), `StoreKitManager` (StoreKit 2, singleton `StoreKitManager.shared`; `isPremium` = active subscription or lifetime unlock; the only source of premium), `MoodExperimentAnalyzer` (experiment maths ported from `../moodly/Moodly/Analytics/`, thresholds in `ExperimentThresholds`, all user-facing wording in `ExperimentFormat`).
- **Views/** `Home/` (companion card, `MoodLoggingSheet` multi-step overlay: mood → emotion → activities/people → journal with sentence-starter prompts, `WardrobeView`), `Insights/` (calendar "year in pixels", mood/activity, mood/people, time-of-day, `WeeklySummaryView` with +3pt review), `Shop/`, `Settings/` (reminders, check-in customization, export, delete-all, badges, premium, about), `Onboarding/` (companion → notifications → premium upsell), `Components/` (`AssetImage`/`CompanionImage` with placeholder fallback, `PremiumFeatureGate.swift`: `PremiumOffer.features` (the only list of what premium includes), `PaywallPurchaseSection` shared by every paywall, `UpgradeSheet`, `OnboardingPremiumUpsell`), `Experiments/` (Insights card, experiments screen, new-experiment sheet, check-in prompt), `Settings/CrisisResourcesView`.
- **Utilities/** `Constants` (points, streaks, notification copy, journal prompts), `AppLinks` (terms, privacy, crisis lines; `AppInfo.versionString`), `ColorPalette` (brand colors, `MoodletTheme` dimensions), `DateExtensions`, `MoodletError`.

## Data Model

| Model | Key fields |
|-------|-----------|
| `MoodExperiment` (V3) | `title`, `sourceTagId?`, `startDate` (start of day), `lengthDays` (7/14), `endedAt?`, `doneDays`/`notDoneDays: [Date]` |
| `MoodEntry` | `id`, `mood: Mood` (5-point), `emotionId?` (finer emotion, maps back to a `Mood`), `timestamp`, `note?` (journal), `activityTags: [String]`, `peopleTags: [String]`, `earnedPoints` |
| `UserProfile` (singleton row) | points, current/longest streak, `lastLogDate`, `streakGraceUsed`, onboarding state, `notificationTimes`, unlocked accessory/background IDs, `unlockedSpecies`, `earnedBadges: [String: Date]`, `reviewedWeekStartDates` (V2), selected emotion/activity/people IDs, custom activities/people as encoded `Data` |
| `Companion` | name, `species` (cat, bear, bunny, frog, fox, penguin; cat is free), `pronouns`, `baseColor`, equipped accessories (to-many) and background |
| `Accessory` / `Background` | name, `imageName`, category (accessory), point `price`, `isPremiumOnly` (legacy field, unused: no catalogue item sets it and premium unlocks no cosmetics), `requiredStreakMilestone?` |

**Schema versioning:** `SchemaV1` (1.0.0) → `SchemaV2` (2.0.0, adds `UserProfile.reviewedWeekStartDates`) → `SchemaV3` (3.0.0, drops the dead `UserProfile.isPremium`/`premiumExpirationDate`, adds `MoodExperiment`), all lightweight stages. Older versions hold **frozen nested copies** of each model; the **current** version (`SchemaV3`) lists the app's **top-level** classes (`Moodlet.UserProfile.self`, ...). If the current version lists nested copies, SwiftData registers those and every fetch of a top-level model crashes with "Failed to cast model" (V2 shipped in the repo that way and crashed on fresh install). To change a model: (1) paste full nested copies of today's top-level models into `SchemaV3` and point its `models` at them, (2) edit the top-level class, (3) add `SchemaV4` listing the top-level classes, (4) add a migration stage, (5) point `MoodletApp` at V4. Never edit a shipped version's nested copies. New models should avoid `@Attribute(.unique)` and give every property a default (CloudKit-ready), like `MoodExperiment`.

### Points System (`Constants.Points` / `Constants.Streaks`)
- Mood log 1pt, activity/people tags 1pt, journal 2pt; weekly review +3pt
- Max 3 point-earning entries per day
- Streak bonuses at 3/7/14/30/100 days (2/5/10/15/25 pts)
- `gracePeriodDays = 2` (48-hour grace) before a streak resets
- Badges (`Badge` enum): first check-in, 3-day and 5-day streak, first purchase, dress up

## Conventions

- `@Observable` + `@Query` + `@Environment(\.modelContext)`; no Combine, no third-party packages.
- Shop items are defined in `ShopCatalog.swift` keyed by `imageName`; `ShopSyncService` adds new items on launch and preserves existing ones. Add items there, not by inserting rows ad hoc.
- Use `AssetImage`/`CompanionImage` for asset lookup so missing art falls back to a placeholder.
- Use `ColorPalette` / `MoodletTheme` tokens, not raw colors.
- Tone (PRD): warm, non-judgmental, no guilt for missed days, no clinical language. Streak loss is never punished beyond reset.
- Commit history shows feature work on `claude/*` branches merged via PR into `main`.

## Brand Colors

- Primary: `#2e8b57` (Sea Green)
- Accent: `#b08d57` (Bronze)
- Text: `#393d3f`; Background: `#f3eff5` (Light Lavender); Surface: `#fcfffc`
- Mood colors: Happy `#FFD93D`, Content `#6BCB77`, Neutral `#B08D57`, Annoyed `#FF8C42`, Sad `#4D96FF`

## Asset Naming & Layering System

Companions use a **layered rendering system**: one base image per species with accessories stacked on top.

### Asset Structure (current state in brackets)
```
Assets.xcassets/
├── Companions/           # One image per species [present: cat, fox, penguin; missing: bear, bunny, frog]
│   └── {species}.imageset/
├── Accessories/
│   ├── Eyes/            # Expression overlays [empty]
│   ├── Tops/            # [bluejacket, skullshirt, varsitypng]
│   ├── Glasses/         # [cool_glasses, orange_glasses, reading_glasses, star_glasses]
│   ├── Hats/            # [nurse, party_hat, pizza]
│   ├── Scarves/         # [empty]
│   └── HeldItems/       # [empty]
└── Backgrounds/         # [empty; all BackgroundDefinitions in ShopCatalog are commented out]
```

### Layer Order (bottom to top)
1. Base Companion → 2. Eyes → 3. Top → 4. Glasses → 5. Hat → 6. Held Item

### Naming Pattern
| Type | Pattern | Example |
|------|---------|---------|
| Companion | `Companions/{species}` | `Companions/cat` |
| Accessory | `Accessories/{Category}/{name}` | `Accessories/Hats/party_hat` |
| Background | `Backgrounds/{name}` | `Backgrounds/cozy_room` |

## Gotchas

1. **CloudKit is not live.** `ModelConfiguration(cloudKitDatabase: .automatic)` falls back to local-only because the target has no iCloud entitlement. Enabling the iCloud/CloudKit capability will likely make `ModelContainer` creation **fatalError on launch**: SwiftData+CloudKit forbids `@Attribute(.unique)` (used on every model's `id`), and requires every non-optional property to have a default value and every relationship to be optional. Fix the models (new schema version) before adding the entitlement, and test on a device with an iCloud account.
2. **Premium = StoreKit only.** Read `StoreKitManager.shared.isPremium` everywhere. There is no premium flag in SwiftData or UserDefaults. Non-cat species show "Coming soon": there is no way to change species after onboarding and bear/bunny/frog have no art.
3. **Paywall promises only what exists.** Add a perk to `PremiumOffer.features` only once it ships. The trial line comes from the product's introductory offer, so it disappears if App Store Connect has no trial.
4. **Every model in two lists.** A new `@Model` must be added to the current schema's `models` (`SchemaV3`) and to `DataService.deleteAllData()`, or it silently survives "Delete All Data". Trigger the reset only via `appState.isDeletingAllData = true`: `ContentView` swaps every screen for a progress view and deletes from there, because deleting a model a visible screen still shows crashes SwiftData ("backing data was detached"). Nested copies in older schema versions are frozen snapshots; never edit them.
5. **Privacy manifest declares UserDefaults (CA92.1)** although app code no longer calls it directly; keep it if `@AppStorage` is added, and update the manifest and App Store label together if iCloud or any SDK is added.
8. Mac/visionOS build settings (`ENABLE_APP_SANDBOX`, `MACOSX_DEPLOYMENT_TARGET`, `XROS_DEPLOYMENT_TARGET`) are template leftovers; `SUPPORTED_PLATFORMS` is iOS only.
9. No crash reporting or analytics are integrated (PRD mentions TelemetryDeck as a possibility). Unknown — confirm with owner before adding any SDK, since it affects the privacy label.

## File Quick Reference

| Task | Key Files |
|------|-----------|
| Mood entry flow | `HomeView.swift`, `MoodLoggingSheet.swift`, `DataService.swift` |
| Emotions/activities/people options | `CheckInOptions.swift`, `CheckInCustomizationView.swift` |
| Points/streaks/badges | `PointsService.swift`, `StreakService.swift`, `BadgeService.swift`, `Constants.swift` |
| Shop | `ShopView.swift`, `ShopCatalog.swift`, `ShopSyncService.swift`, `Accessory.swift`, `Background.swift` |
| Subscriptions / paywall | `StoreKitManager.swift`, `PremiumFeatureGate.swift`, `SettingsView.swift` (`PremiumView`), `Moodlet.storekit` |
| Mood experiments (premium) | `MoodExperiment.swift`, `MoodExperimentAnalyzer.swift`, `Views/Experiments/*`, `MoodLoggingSheet.swift` (check-in prompt) |
| Notifications | `NotificationService.swift`, `MoodletApp.swift` (`AppDelegate`), `AppState.swift` |
| Schema changes | `Models/*.swift`, `SchemaVersions.swift`, `MigrationPlan.swift`, `MoodletApp.swift` |
| Styling | `ColorPalette.swift` (brand colors, `MoodletTheme` dimensions) |
| Companion | `Companion.swift`, `CompanionView.swift`, `WardrobeView.swift`, `AssetImage.swift` |

## Documentation

Detailed specs in `Moodlet/` (status sections last updated Dec 17, 2025, so partly stale: onboarding, badges and weekly review have since shipped):
- `moodlet-prd-updated.md`: product requirements, competitor notes, monetization, phases, ASO keywords
- `moodlet-technical-spec.md`: implementation reference
