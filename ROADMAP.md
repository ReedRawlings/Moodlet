# Moodlet Roadmap

_Last reviewed: 2026-11-27 (branch `claude/moodlet-premium-experiments`, pushed, not merged to `main`)._

## Status

**Ship-readiness: ~55%.**

**2026-11-27 premium work (committed on `claude/moodlet-premium-experiments`, studio-reviewed):** the "what changes your mood" experiments are built and gated by StoreKit; `StoreKitManager` handles the lifetime unlock; one paywall component lists only the experiments, reads the trial from the product, shows price, period and auto-renewal, and links Terms and Privacy; `Moodlet.storekit`, `PrivacyInfo.xcprivacy`, a crisis resources screen, schema V3, a shared scheme and a test target were added. Found and fixed a crash on every fresh install (SwiftData schema setup; present since V2). Review fixes: "Delete All Data" was a stub that deleted nothing; it now deletes everything including experiments and returns to onboarding. StoreKit starts at launch and re-checks entitlements on foreground. Premium no longer unlocks any shop item.

The core loop works end to end in code: onboarding (pick companion, reminders, premium upsell), multi-step mood logging (mood, emotion, activities, people, journal with prompts), points, streaks with a 48h grace period, badges, a points shop with wardrobe/equip, insights (calendar, mood vs activities/people, time of day), weekly summary with review bonus, reminder notifications with quick-log actions, CSV/JSON export, delete-all, and StoreKit 2 purchases (two subscriptions plus a lifetime unlock) with restore. Schema versioning (V1 → V2 → V3) is in place. About 9.2k Swift lines, Apple frameworks only.

**Owner decision 2026-11-27: one mood app, with a small charge.** moodly stays retired and is not revived as a second app. Its "what changes your mood" idea (pick one small change, log for a week or two, see whether your mood moved) comes into Moodlet as the paid part, using the math in `../moodly/Moodly/Analytics/`. **Pricing (owner decision 2026-11-27): $1.99 a month, $9.99 a year, or $19.99 once to unlock forever.** The monthly and yearly products match the IDs already in code (`com.moodlet.premium.monthly` / `.yearly`); the lifetime unlock is a new non-consumable product that `StoreKitManager` needs to treat as premium too. This replaces the PRD's $4.99 / $29.99 / $79.99. **Trial (owner decision 2026-11-27): 7-day free trial on the monthly and yearly plans; none on the lifetime unlock (a one-time purchase can't have one).** The paywall may say "7-day free trial" only once the introductory offer exists on both products in App Store Connect, in every territory. SpendLess got a "fake free trial" review for promising one that wasn't set up. Paywall copy should promise only that feature plus whatever companion art really exists.

What keeps it from shipping is mostly store plumbing, content and honesty of the premium offer, not core features:
- App Store Connect has nothing yet: no app record, products or trials (blocker 4).
- The Terms and Privacy pages the app links to are not published yet (INBOX 14).
- Companion art is incomplete (3 of 6 species, 10 accessories, 0 backgrounds).
- No crash reporting, no evidence of device or TestFlight testing (Unknown — confirm with owner). Unit tests cover premium, experiments, migration and delete-all only.

## Blockers to first App Store release

1. ~~**Premium entitlement not wired to content.**~~ Done 2026-11-27 (StoreKit only). `ShopView`/`SettingsView` check `UserProfile.isPremium`, which is never set; only `StoreKitManager.isPremium` reflects purchases. A subscriber gets nothing. Use one source of truth (StoreKit) everywhere.
2. ~~**Paywall promises features that don't exist**~~ Done 2026-11-27: premium is the experiments feature; species show "Coming soon". ("100+ exclusive accessories", "Seasonal exclusive items", "All 6 species", "Advanced insights", "iCloud backup & sync"). Either build them or cut the copy to what is real. Guideline 2.3.1 / 3.1.2 rejection risk. Decide what premium actually is for v1.0 (Unknown — confirm with owner).
3. **iCloud sync decision.** Either remove the iCloud claim and ship local-only, or make the models CloudKit-compatible (drop `@Attribute(.unique)`, add defaults, optional relationships; new `SchemaV3` + migration), add the iCloud/CloudKit entitlement and container, and test on device. Adding the entitlement without the model changes will likely crash at launch.
4. **App Store Connect setup** (`.storekit` file done 2026-11-27; lifetime product `com.moodlet.premium.lifetime` added): app record, subscription group with `com.moodlet.premium.monthly` / `.yearly`, prices, intro offer (if any), localized subscription names. Add a `.storekit` config file for local testing.
5. ~~**Legal links:**~~ Done in code 2026-11-27 (`yourfutureself.is/terms`, `/privacy`); the pages themselves still need publishing (INBOX 14). real privacy policy and terms of use (EULA) URLs replacing `example.com` in `SettingsView`, and also linked **on every paywall** (`PremiumFeatureGate.swift` has the auto-renew text but no Terms/Privacy links, which 3.1.2 requires).
6. ~~**`PrivacyInfo.xcprivacy`:**~~ Done 2026-11-27. declare `UserDefaults` required-reason API (CA92.1), no tracking, and data types collected (none leave the device unless iCloud is enabled).
7. **Companion art:** minimum is art for every species the app offers (bear, bunny, frog missing) or hide unfinished species; a handful of backgrounds or remove the Backgrounds shop category. Replace the AI-generated placeholder app icon with a final icon (plus dark/tinted variants); confirm rights to any AI-generated art (Unknown — confirm with owner).
8. ~~**Mental-health safety basics:**~~ Done 2026-11-27 ("Get Help Now" in Settings and on the experiments screen, not-medical note). a short "not a substitute for professional care" note (onboarding or About) and a "Get help now" entry in Settings with crisis resources (e.g. 988 in the US, or a findahelpline.com link for other regions). Expected by reviewers for mood/journaling apps and good practice.
9. **Store assets:** screenshots (6.9" iPhone and 13" iPad, since iPad is enabled), app preview optional, description, keywords, support URL, age rating questionnaire, App Privacy nutrition label.
10. **QA pass on device:** notification quick actions, streak edge cases across time zones/DST, migration from V1 data, export share sheet, iPad layouts and landscape (iPhone allows landscape; consider portrait-only), Dynamic Type, VoiceOver labels, dark mode.

## Next version (1.1)

- **Context-aware journal prompts:** prompts that react to a mood drop/improvement vs the recent average and to selected activities. Port from `../moodly/Moodly/Utilities/PromptGenerator.swift` + `Resources/Prompts.json`, rewritten in Moodlet's warm tone.
- **Widgets + App Intents:** home/lock screen quick-log widget and a "Log mood" Shortcut (PRD Phase 2).
- **More cosmetics** to justify the subscription: backgrounds, eyes/scarves/held items, seasonal drops.
- **Companion personality/animation:** idle animation (constants already exist for 12fps / 24 frames), reactions to logged mood.
- Unit tests for `PointsService`, `StreakService`, `BadgeService` (migrations and premium are covered).
- Experiment reminders: an optional evening nudge while an experiment runs, if users forget to answer.

## Backlog

- Apple Intelligence (Foundation Models) on-device weekly reflection summaries (PRD has a detailed spec; needs UX definition and safety review before building)
- HealthKit State of Mind write/read (iOS 17+ API); sleep/steps correlation
- Apple Watch quick log
- One-time cosmetic packs (PRD idea; lifetime unlock shipped as a product)
- Custom app icons and themes (premium)
- Voice-to-text journaling
- Proactive gentle nudges (e.g. "you haven't logged a walk in a while and walks tend to lift your mood"), inspired by `../moodly` `TriggerManager`; any "low mood streak" nudge must link to support resources and avoid clinical language
- Localization (string catalog is enabled; no translations yet)

## Store listing / ASO notes

- **Category:** Health & Fitness (primary), Lifestyle (secondary), per PRD.
- **Name/subtitle idea:** "Moodlet: Mood Tracker & Pet" / "Daily check-ins with a cozy companion". Name availability on the App Store is Unknown — confirm with owner.
- **Keywords (PRD):** mood tracker, journal, mental health, self care, mood diary, wellness, mindfulness, mood log, daily journal, emotional health. Prefer "self-care", "mood diary", "feelings journal", "emotions", "check-in", "pet", "companion" over the bare "mental health" term in visible copy (see Risks).
- **Differentiator vs Finch / Daylio:** companion reflects your moods rather than rewarding productivity; private by default; no ads; free core.
- **Screenshots:** companion card with outfit, the mood logging overlay, year-in-pixels calendar, weekly summary, wardrobe/shop.
- Competitors to watch: Finch, Daylio, Bearable, Pixels, Reflectly, How We Feel.

## Risks

- **Mental-health claims (Guidelines 1.4.1, 5.1.1, 2.3):** keep copy to self-reflection and wellbeing; never claim to treat, diagnose, reduce anxiety/depression, or "improve mental health". Include a not-medical-advice note and crisis resources. Insights wording should describe correlations, not causes ("you often log Happy on days with Walks").
- **Privacy (5.1.1, 5.1.2):** journal text and people tags are sensitive. Today everything is on-device; the PRD promise "your moods never leave your device unless you export" becomes false once iCloud sync ships, so update the policy and label then. Any analytics/crash SDK must not see entry content and must be declared. Privacy manifest added 2026-11-27 (no data collected).
- **Subscription disclosure (3.1.2):** paywalls must show price, period, auto-renew terms (present), plus functional Terms of Use and Privacy Policy links (in the app; pages unpublished), and must deliver every listed benefit (now only the experiments). Restore Purchases exists. Avoid the onboarding paywall feeling mandatory; make the dismiss control obvious.
- **Misleading premium content (2.3.1):** listed premium items/species without art or entitlement wiring is the single most likely rejection.
- **Gamification and wellbeing:** streak pressure can feel punitive in a mood app; the grace period and no-guilt copy help. Keep it that way.
- **Technical debt noted in review (2026-11-27, not blocking yet):** V1 → V3 migration is untested (only V2 → V3 has a test); `MoodletApp` still calls `fatalError` if the `ModelContainer` fails to open, so a bad migration crashes on launch instead of recovering; the repo has no `.gitignore`, and a tracked `xcuserdata` plist predates the premium branch.
- **Technical:** CloudKit migration of an already-shipped local store is harder after launch; decide sync before v1.0 if possible. iOS 26.1 minimum limits the addressable audience.
- **AI-generated artwork** (icon file is named `Gemini_Generated_Image_…`): check licensing and visual quality before it becomes the store face of the app.
