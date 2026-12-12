//
//  ContentView.swift
//  Moodlet
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.appState) private var appState
    @Query private var userProfiles: [UserProfile]
    @Query private var companions: [Companion]

    private var hasCompletedOnboarding: Bool {
        userProfiles.first?.onboardingCompleted ?? false
    }

    private var hasCompanion: Bool {
        !companions.isEmpty
    }

    var body: some View {
        Group {
            if appState.isDeletingAllData {
                // Every screen that showed a model is gone before this runs.
                ProgressView("Deleting your data…")
                    .task { deleteAllData() }
            } else if hasCompletedOnboarding && hasCompanion {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .alert("Couldn't delete your data", isPresented: Binding(
            get: { appState.deleteAllDataError != nil },
            set: { if !$0 { appState.deleteAllDataError = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(appState.deleteAllDataError ?? "")
        }
    }

    private func deleteAllData() {
        let service = DataService()
        service.configure(with: modelContext)
        do {
            try service.deleteAllData()
            // The reminder times were deleted with the profile, so stop the
            // reminders already scheduled; onboarding asks again.
            DependencyContainer.shared.notificationService.cancelAllNotifications()
            appState.selectedTab = .home
        } catch {
            appState.deleteAllDataError = error.localizedDescription
        }
        appState.isDeletingAllData = false
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [
            Companion.self,
            MoodEntry.self,
            UserProfile.self,
            Accessory.self,
            Background.self,
            MoodExperiment.self
        ], inMemory: true)
}
