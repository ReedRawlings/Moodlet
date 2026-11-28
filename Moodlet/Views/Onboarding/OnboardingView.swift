//
//  OnboardingView.swift
//  Moodlet
//

import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.appState) private var appState
    @Query private var userProfiles: [UserProfile]

    @State private var currentStep: OnboardingStep = .companion
    @State private var selectedSpecies: CompanionSpecies = .cat
    @State private var companionName: String = ""
    @FocusState private var isNameFocused: Bool

    // Notification settings
    @State private var enableNotifications: Bool = true
    @State private var notificationTimes: [Date] = [
        Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? Date(),
        Calendar.current.date(from: DateComponents(hour: 20, minute: 0)) ?? Date()
    ]

    private let maxNotificationTimes = 5

    private enum OnboardingStep {
        case companion
        case notifications
        case premium
    }

    private var userProfile: UserProfile? {
        userProfiles.first
    }

    private var canContinueCompanionStep: Bool {
        !companionName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            switch currentStep {
            case .companion:
                companionStepView
            case .notifications:
                notificationStepView
            case .premium:
                premiumStepView
            }
        }
        .background(Color.moodletBackground)
        .onTapGesture {
            isNameFocused = false
        }
    }

    // MARK: - Companion Step

    private var companionStepView: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: MoodletTheme.largeSpacing) {
                    // Header
                    VStack(spacing: MoodletTheme.spacing) {
                        Text("Welcome to Moodlet")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.moodletTextPrimary)

                        Text("Choose your companion to help track your moods")
                            .font(.subheadline)
                            .foregroundStyle(Color.moodletTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)

                    // Species Selection
                    VStack(spacing: MoodletTheme.spacing) {
                        Text("Pick your Moodlet")
                            .font(.headline)
                            .foregroundStyle(Color.moodletTextPrimary)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: MoodletTheme.spacing) {
                            ForEach(CompanionSpecies.allCases) { species in
                                SpeciesSelectionCard(
                                    species: species,
                                    isSelected: selectedSpecies == species,
                                    isLocked: species.isPremium
                                ) {
                                    if !species.isPremium {
                                        withAnimation(.spring(response: 0.3)) {
                                            selectedSpecies = species
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Name Input
                    VStack(spacing: MoodletTheme.spacing) {
                        Text("Give them a name")
                            .font(.headline)
                            .foregroundStyle(Color.moodletTextPrimary)

                        TextField("Enter a name", text: $companionName)
                            .textFieldStyle(.plain)
                            .foregroundStyle(Color.moodletTextPrimary)
                            .padding()
                            .background(Color.moodletSurface)
                            .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
                            .overlay(
                                RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius)
                                    .stroke(Color.moodletPrimary.opacity(0.3), lineWidth: 1)
                            )
                            .focused($isNameFocused)
                    }
                }
                .padding()
            }

            // Continue Button
            Button {
                createCompanionAndContinue()
            } label: {
                Text("Continue")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(canContinueCompanionStep ? Color.moodletPrimary : Color.moodletPrimary.opacity(0.5))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
            }
            .disabled(!canContinueCompanionStep)
            .padding()
        }
    }

    // MARK: - Notification Step

    private var notificationStepView: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: MoodletTheme.largeSpacing) {
                    // Header
                    VStack(spacing: MoodletTheme.spacing) {
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.moodletPrimary)
                            .padding(.bottom, 8)

                        Text("Stay on Track")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.moodletTextPrimary)

                        Text("Get gentle reminders to check in with yourself")
                            .font(.subheadline)
                            .foregroundStyle(Color.moodletTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)

                    // Enable Notifications Toggle
                    VStack(spacing: MoodletTheme.spacing) {
                        Toggle(isOn: $enableNotifications) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Enable Reminders")
                                    .font(.headline)
                                    .foregroundStyle(Color.moodletTextPrimary)
                                Text("We'll send friendly nudges at your preferred times")
                                    .font(.caption)
                                    .foregroundStyle(Color.moodletTextSecondary)
                            }
                        }
                        .tint(Color.moodletPrimary)
                        .padding()
                        .background(Color.moodletSurface)
                        .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
                    }

                    if enableNotifications {
                        notificationTimesSection
                    }
                }
                .padding()
            }

            // Buttons
            VStack(spacing: 12) {
                Button {
                    Task {
                        await setupNotificationsAndContinue()
                    }
                } label: {
                    Text(enableNotifications ? "Enable Notifications" : "Continue Without Notifications")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.moodletPrimary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
                }

                if enableNotifications {
                    Button {
                        enableNotifications = false
                        Task {
                            await setupNotificationsAndContinue()
                        }
                    } label: {
                        Text("Maybe Later")
                            .font(.subheadline)
                            .foregroundStyle(Color.moodletTextSecondary)
                    }
                }
            }
            .padding()
        }
    }

    // MARK: - Notification Times Section

    @ViewBuilder
    private var notificationTimesSection: some View {
        VStack(spacing: MoodletTheme.spacing) {
            HStack {
                Text("Check-in Times")
                    .font(.headline)
                    .foregroundStyle(Color.moodletTextPrimary)
                Spacer()
                Text("\(notificationTimes.count)/\(maxNotificationTimes)")
                    .font(.caption)
                    .foregroundStyle(Color.moodletTextSecondary)
            }

            notificationTimesList

            addTimeButton
        }
        .padding()
        .background(Color.moodletSurface)
        .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
    }

    @ViewBuilder
    private var notificationTimesList: some View {
        ForEach(notificationTimes.indices, id: \.self) { index in
            makeNotificationRow(at: index)
        }
    }

    private func makeNotificationRow(at index: Int) -> some View {
        OnboardingNotificationTimeRow(
            time: $notificationTimes[index],
            icon: iconForTimeIndex(index),
            color: colorForTimeIndex(index),
            canRemove: notificationTimes.count > 1
        ) {
            removeNotificationTime(at: index)
        }
    }

    private func removeNotificationTime(at index: Int) {
        withAnimation {
            _ = notificationTimes.remove(at: index)
        }
    }

    @ViewBuilder
    private var addTimeButton: some View {
        if notificationTimes.count < maxNotificationTimes {
            Button {
                withAnimation {
                    let newTime = Calendar.current.date(from: DateComponents(hour: 12, minute: 0)) ?? Date()
                    notificationTimes.append(newTime)
                }
            } label: {
                Label("Add Check-in Time", systemImage: "plus.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletPrimary)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.moodletSurface)
                    .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.smallCornerRadius))
            }
        }
    }

    // MARK: - Actions

    private func createCompanionAndContinue() {
        let trimmedName = companionName.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        // Create the companion
        let companion = Companion(
            name: trimmedName,
            species: selectedSpecies,
            pronouns: .they,
            baseColor: "2e8b57"
        )
        modelContext.insert(companion)

        // Move to notification step
        withAnimation(.easeInOut(duration: 0.3)) {
            currentStep = .notifications
        }
    }

    private func setupNotificationsAndContinue() async {
        guard let profile = userProfile else { return }

        if enableNotifications && !notificationTimes.isEmpty {
            // Request permission
            let granted = await appState.notificationService.requestPermission()

            if granted {
                // Schedule notifications with user's emotion preferences
                try? await appState.notificationService.scheduleNotifications(
                    times: notificationTimes,
                    emotionIds: profile.selectedEmotionIds
                )

                // Save to profile
                profile.notificationsEnabled = true
                profile.notificationTimes = notificationTimes
            } else {
                // Permission denied
                profile.notificationsEnabled = false
                profile.notificationTimes = []
            }
        } else {
            profile.notificationsEnabled = false
            profile.notificationTimes = []
        }

        // Move to premium step
        withAnimation(.easeInOut(duration: 0.3)) {
            currentStep = .premium
        }
    }

    private func iconForTimeIndex(_ index: Int) -> String {
        let icons = ["sunrise.fill", "sun.max.fill", "sun.haze.fill", "sunset.fill", "moon.fill"]
        return icons[index % icons.count]
    }

    private func colorForTimeIndex(_ index: Int) -> Color {
        let colors: [Color] = [.orange, .yellow, .orange, .pink, .indigo]
        return colors[index % colors.count]
    }

    private func completeOnboarding() {
        guard let profile = userProfile else { return }
        profile.onboardingCompleted = true
    }

    // MARK: - Premium Step

    private var premiumStepView: some View {
        OnboardingPremiumUpsell {
            completeOnboarding()
        }
    }
}

// MARK: - Species Selection Card

struct SpeciesSelectionCard: View {
    let species: CompanionSpecies
    let isSelected: Bool
    let isLocked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.moodletPrimary.opacity(0.2) : Color.moodletSurface)
                        .frame(width: 70, height: 70)

                    CompanionImage(species: species, size: 60)

                    if isLocked {
                        Circle()
                            .fill(Color.black.opacity(0.4))
                            .frame(width: 70, height: 70)

                        Image(systemName: "lock.fill")
                            .foregroundStyle(.white)
                            .font(.title3)
                    }
                }
                .overlay(
                    Circle()
                        .stroke(isSelected ? Color.moodletPrimary : Color.clear, lineWidth: 3)
                        .frame(width: 70, height: 70)
                )

                Text(species.displayName)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundStyle(isLocked ? Color.moodletTextTertiary : Color.moodletTextPrimary)

                if isLocked {
                    Text("Coming soon")
                        .font(.caption2)
                        .foregroundStyle(Color.moodletAccent)
                }
            }
        }
        .buttonStyle(.plain)
        .opacity(isLocked ? 0.7 : 1.0)
    }
}

// MARK: - Onboarding Notification Time Row

struct OnboardingNotificationTimeRow: View {
    @Binding var time: Date
    let icon: String
    let color: Color
    let canRemove: Bool
    let onRemove: () -> Void

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 24)

            DatePicker(
                "",
                selection: $time,
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()

            Spacer()

            if canRemove {
                Button(action: onRemove) {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(Color.red)
                }
            }
        }
        .padding()
        .background(Color.moodletSurface)
        .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.smallCornerRadius))
    }
}

#Preview {
    OnboardingView()
        .modelContainer(for: [
            Companion.self,
            MoodEntry.self,
            UserProfile.self,
            Accessory.self,
            Background.self,
            MoodExperiment.self
        ], inMemory: true)
}
