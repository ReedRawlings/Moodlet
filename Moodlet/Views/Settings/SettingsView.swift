//
//  SettingsView.swift
//  Moodlet
//

import SwiftUI
import SwiftData
import StoreKit

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]
    @Query private var companions: [Companion]

    @State private var showingExportSheet = false
    @State private var showingNotificationSettings = false
    @State private var showingCompanionCustomization = false
    @State private var showingAbout = false

    private var storeManager = StoreKitManager.shared

    private var userProfile: UserProfile? {
        userProfiles.first
    }

    private var companion: Companion? {
        companions.first
    }

    var body: some View {
        NavigationStack {
            List {
                // Companion Section
                if let companion = companion {
                    Section {
                        companionRow(companion)
                    } header: {
                        Text("Your Moodlet")
                    }
                }

                // Badges Section
                if let profile = userProfile {
                    Section {
                        BadgesGridView(userProfile: profile)
                    } header: {
                        Text("Badges")
                    }
                }

                // Check-in Section
                Section {
                    NavigationLink {
                        CheckInCustomizationView()
                    } label: {
                        SettingsRow(
                            icon: "slider.horizontal.3",
                            iconColor: .moodletPrimary,
                            title: "Customize Check-in"
                        )
                    }
                } header: {
                    Text("Check-in")
                }

                // Account Section
                Section {
                    premiumRow

                    NavigationLink {
                        NotificationSettingsView()
                    } label: {
                        SettingsRow(
                            icon: "bell.fill",
                            iconColor: .orange,
                            title: "Notifications"
                        )
                    }
                } header: {
                    Text("Account")
                }

                // Data Section
                Section {
                    Button {
                        showingExportSheet = true
                    } label: {
                        SettingsRow(
                            icon: "square.and.arrow.up",
                            iconColor: .moodletPrimary,
                            title: "Export Data"
                        )
                    }

                    NavigationLink {
                        DataManagementView()
                    } label: {
                        SettingsRow(
                            icon: "externaldrive.fill",
                            iconColor: .gray,
                            title: "Data Management"
                        )
                    }
                } header: {
                    Text("Data")
                }

                // Support Section
                Section {
                    NavigationLink {
                        CrisisResourcesView()
                    } label: {
                        SettingsRow(
                            icon: "heart.text.square.fill",
                            iconColor: .red,
                            title: "Get Help Now"
                        )
                    }

                    NavigationLink {
                        AboutView()
                    } label: {
                        SettingsRow(
                            icon: "info.circle.fill",
                            iconColor: .blue,
                            title: "About Moodlet"
                        )
                    }

                    Link(destination: AppLinks.privacy) {
                        SettingsRow(
                            icon: "hand.raised.fill",
                            iconColor: .purple,
                            title: "Privacy Policy",
                            showChevron: false
                        )
                    }

                    Link(destination: AppLinks.terms) {
                        SettingsRow(
                            icon: "doc.text.fill",
                            iconColor: .purple,
                            title: "Terms of Use",
                            showChevron: false
                        )
                    }
                } header: {
                    Text("Support")
                }

                // App Info
                Section {
                    HStack {
                        Text("Version")
                            .foregroundStyle(Color.moodletTextPrimary)
                        Spacer()
                        Text(AppInfo.versionString)
                            .foregroundStyle(Color.moodletTextSecondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingExportSheet) {
                ExportView()
            }
        }
    }

    // MARK: - Companion Row

    private func companionRow(_ companion: Companion) -> some View {
        NavigationLink {
            CompanionCustomizationView(companion: companion)
        } label: {
            HStack(spacing: MoodletTheme.spacing) {
                // Companion avatar placeholder
                ZStack {
                    Circle()
                        .fill(Color(hex: companion.baseColor))
                        .frame(width: 50, height: 50)

                    Text(speciesEmoji(for: companion.species))
                        .font(.title2)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(companion.name)
                        .font(.headline)
                        .foregroundStyle(Color.moodletTextPrimary)

                    Text("\(companion.species.displayName) · \(companion.pronouns.displayName)")
                        .font(.caption)
                        .foregroundStyle(Color.moodletTextSecondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func speciesEmoji(for species: CompanionSpecies) -> String {
        switch species {
        case .cat: return "🐱"
        case .bear: return "🐻"
        case .bunny: return "🐰"
        case .frog: return "🐸"
        case .fox: return "🦊"
        case .penguin: return "🐧"
        }
    }

    // MARK: - Premium Row

    private var premiumRow: some View {
        NavigationLink {
            PremiumView()
        } label: {
            HStack(spacing: MoodletTheme.spacing) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            LinearGradient(
                                colors: [.moodletPrimary, .moodletAccent],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 32, height: 32)

                    Image(systemName: "star.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Moodlet Premium")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(Color.moodletTextPrimary)

                    Text(storeManager.isPremium ? "Active" : "Mood experiments")
                        .font(.caption)
                        .foregroundStyle(storeManager.isPremium ? Color.moodletPrimary : Color.moodletTextSecondary)
                }
            }
        }
    }
}

// MARK: - Settings Row

struct SettingsRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    var showChevron: Bool = true

    var body: some View {
        HStack(spacing: MoodletTheme.spacing) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 28, height: 28)

                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(iconColor)
            }

            Text(title)
                .foregroundStyle(Color.moodletTextPrimary)

            if !showChevron {
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(Color.moodletTextTertiary)
            }
        }
    }
}

// MARK: - Badges Grid View

struct BadgesGridView: View {
    let userProfile: UserProfile
    @State private var selectedBadge: Badge?

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: MoodletTheme.spacing) {
            ForEach(Badge.allCases) { badge in
                BadgeCard(
                    badge: badge,
                    isEarned: userProfile.hasBadge(badge)
                ) {
                    selectedBadge = badge
                }
            }
        }
        .padding(.vertical, MoodletTheme.smallSpacing)
        .sheet(item: $selectedBadge) { badge in
            BadgeDetailSheet(
                badge: badge,
                earnedDate: userProfile.badgeEarnedDate(badge)
            )
        }
    }
}

// MARK: - Badge Card

struct BadgeCard: View {
    let badge: Badge
    let isEarned: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(isEarned ? badge.color.opacity(0.2) : Color.moodletBackground)
                        .frame(width: 50, height: 50)

                    Image(systemName: badge.icon)
                        .font(.title2)
                        .foregroundStyle(isEarned ? badge.color : Color.moodletTextTertiary)

                    if !isEarned {
                        Circle()
                            .fill(Color.black.opacity(0.1))
                            .frame(width: 50, height: 50)

                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(Color.moodletTextTertiary)
                    }
                }

                Text(isEarned ? badge.name : "???")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(isEarned ? Color.moodletTextPrimary : Color.moodletTextTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Badge Detail Sheet

struct BadgeDetailSheet: View {
    let badge: Badge
    let earnedDate: Date?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: MoodletTheme.largeSpacing) {
                // Badge icon
                ZStack {
                    Circle()
                        .fill(earnedDate != nil ? badge.color.opacity(0.2) : Color.moodletBackground)
                        .frame(width: 100, height: 100)

                    Image(systemName: badge.icon)
                        .font(.system(size: 44))
                        .foregroundStyle(earnedDate != nil ? badge.color : Color.moodletTextTertiary)

                    if earnedDate == nil {
                        Circle()
                            .fill(Color.black.opacity(0.2))
                            .frame(width: 100, height: 100)

                        Image(systemName: "lock.fill")
                            .font(.title)
                            .foregroundStyle(Color.moodletTextTertiary)
                    }
                }

                // Badge info
                VStack(spacing: 8) {
                    Text(badge.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.moodletTextPrimary)

                    Text(badge.description)
                        .font(.subheadline)
                        .foregroundStyle(Color.moodletTextSecondary)
                        .multilineTextAlignment(.center)

                    if let date = earnedDate {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.moodletPrimary)
                            Text("Earned \(date.relativeDescription)")
                                .font(.caption)
                                .foregroundStyle(Color.moodletPrimary)
                        }
                        .padding(.top, 8)
                    } else {
                        Text("Not yet earned")
                            .font(.caption)
                            .foregroundStyle(Color.moodletTextTertiary)
                            .padding(.top, 8)
                    }
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Badge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Notification Settings View

struct NotificationSettingsView: View {
    @Environment(\.appState) private var appState
    @Query private var userProfiles: [UserProfile]

    @State private var notificationsEnabled = false
    @State private var notificationTimes: [Date] = []
    @State private var permissionDenied = false
    @State private var isLoading = false
    @State private var editingTimeIndex: Int?

    private let maxNotifications = 5

    private var userProfile: UserProfile? {
        userProfiles.first
    }

    private var canAddMoreNotifications: Bool {
        notificationTimes.count < maxNotifications
    }

    var body: some View {
        List {
            Section {
                Toggle("Enable Notifications", isOn: $notificationsEnabled)
                    .onChange(of: notificationsEnabled) { _, newValue in
                        Task {
                            await handleNotificationToggle(enabled: newValue)
                        }
                    }
            } footer: {
                if permissionDenied {
                    Text("Notification permission was denied. Please enable notifications in Settings > Moodlet to receive reminders.")
                        .foregroundStyle(.red)
                } else {
                    Text("Gentle reminders to check in with yourself")
                }
            }

            if notificationsEnabled && !permissionDenied {
                Section {
                    ForEach(Array(notificationTimes.enumerated()), id: \.offset) { index, time in
                        NotificationTimeRow(
                            time: Binding(
                                get: { notificationTimes[index] },
                                set: { newTime in
                                    notificationTimes[index] = newTime
                                    Task { await updateNotificationSchedule() }
                                }
                            ),
                            onDelete: {
                                deleteNotification(at: index)
                            }
                        )
                    }

                    if canAddMoreNotifications {
                        Button {
                            addNotification()
                        } label: {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(Color.moodletPrimary)
                                Text("Add Reminder")
                                    .foregroundStyle(Color.moodletPrimary)
                            }
                        }
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("You can set up to \(maxNotifications) daily reminders")
                }
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .disabled(isLoading)
        .onAppear {
            loadSavedSettings()
        }
    }

    private func loadSavedSettings() {
        guard let profile = userProfile else { return }

        notificationsEnabled = profile.notificationsEnabled
        notificationTimes = profile.notificationTimes.sorted()

        // If no times saved but notifications enabled, add a default
        if notificationTimes.isEmpty && notificationsEnabled {
            let defaultTime = Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? Date()
            notificationTimes = [defaultTime]
        }

        // Check current permission status
        Task {
            await appState.notificationService.checkPermission()
            if notificationsEnabled && !appState.notificationService.hasPermission {
                await MainActor.run {
                    permissionDenied = true
                }
            }
        }
    }

    private func addNotification() {
        // Find a good default time that doesn't conflict with existing times
        let existingHours = Set(notificationTimes.map { Calendar.current.component(.hour, from: $0) })
        let preferredHours = [9, 12, 15, 18, 21] // Morning, noon, afternoon, evening, night

        var newHour = 12
        for hour in preferredHours {
            if !existingHours.contains(hour) {
                newHour = hour
                break
            }
        }

        let newTime = Calendar.current.date(from: DateComponents(hour: newHour, minute: 0)) ?? Date()
        notificationTimes.append(newTime)
        notificationTimes.sort()

        Task { await updateNotificationSchedule() }
    }

    private func deleteNotification(at index: Int) {
        guard index < notificationTimes.count else { return }
        notificationTimes.remove(at: index)
        Task { await updateNotificationSchedule() }
    }

    private func handleNotificationToggle(enabled: Bool) async {
        isLoading = true
        defer { isLoading = false }

        guard let profile = userProfile else { return }

        if enabled {
            // Request permission if not already granted
            let granted = await appState.notificationService.requestPermission()

            await MainActor.run {
                if granted {
                    permissionDenied = false
                    profile.notificationsEnabled = true

                    // Add a default time if none exist
                    if notificationTimes.isEmpty {
                        let defaultTime = Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? Date()
                        notificationTimes = [defaultTime]
                    }
                } else {
                    permissionDenied = true
                    notificationsEnabled = false
                    profile.notificationsEnabled = false
                }
            }

            if granted {
                await updateNotificationSchedule()
            }
        } else {
            // Disable notifications
            appState.notificationService.cancelAllNotifications()
            await MainActor.run {
                profile.notificationsEnabled = false
                profile.notificationTimes = []
            }
        }
    }

    private func updateNotificationSchedule() async {
        guard let profile = userProfile else { return }
        guard notificationsEnabled && appState.notificationService.hasPermission else { return }

        let sortedTimes = notificationTimes.sorted()

        // Schedule notifications with user's emotion preferences
        if !sortedTimes.isEmpty {
            try? await appState.notificationService.scheduleNotifications(
                times: sortedTimes,
                emotionIds: profile.selectedEmotionIds
            )
        } else {
            appState.notificationService.cancelAllNotifications()
        }

        // Save to profile
        await MainActor.run {
            profile.notificationTimes = sortedTimes
        }
    }
}

// MARK: - Notification Time Row

struct NotificationTimeRow: View {
    @Binding var time: Date
    let onDelete: () -> Void

    var body: some View {
        HStack {
            DatePicker(
                "",
                selection: $time,
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()

            Spacer()

            Text(timeDescription)
                .font(.caption)
                .foregroundStyle(Color.moodletTextSecondary)

            Button(action: onDelete) {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
    }

    private var timeDescription: String {
        let hour = Calendar.current.component(.hour, from: time)
        switch hour {
        case 5..<12:
            return "Morning"
        case 12..<17:
            return "Afternoon"
        case 17..<21:
            return "Evening"
        default:
            return "Night"
        }
    }
}

// MARK: - Data Management View

struct DataManagementView: View {
    @Environment(\.appState) private var appState
    @State private var showingDeleteConfirmation = false

    var body: some View {
        List {
            Section {
                Text("Your data is stored locally on your device and synced to iCloud if enabled.")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextSecondary)
            }

            Section {
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text("Delete All Data")
                    }
                }
            } footer: {
                Text("This will permanently delete all your mood entries, journal notes, and settings. This action cannot be undone.")
            }
        }
        .navigationTitle("Data Management")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete All Data?", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                appState.isDeletingAllData = true
            }
        } message: {
            Text("This will permanently delete all your data. This action cannot be undone.")
        }

    }
}

// MARK: - Export View

struct ExportView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var exportFormat: ExportFormat = .csv
    @State private var isExporting = false

    enum ExportFormat: String, CaseIterable, Identifiable {
        case csv = "CSV"
        case json = "JSON"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: MoodletTheme.largeSpacing) {
                Image(systemName: "doc.text")
                    .font(.system(size: 60))
                    .foregroundStyle(Color.moodletPrimary)

                Text("Export Your Data")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Download all your mood entries and journal notes")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextSecondary)
                    .multilineTextAlignment(.center)

                Picker("Format", selection: $exportFormat) {
                    ForEach(ExportFormat.allCases) { format in
                        Text(format.rawValue).tag(format)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                Spacer()

                Button {
                    isExporting = true
                    // Export logic here
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                        isExporting = false
                        dismiss()
                    }
                } label: {
                    HStack {
                        if isExporting {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "square.and.arrow.up")
                        }
                        Text(isExporting ? "Exporting..." : "Export")
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.moodletPrimary)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
                }
                .disabled(isExporting)
            }
            .padding()
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - About View

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: MoodletTheme.largeSpacing) {
                // App Icon placeholder
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [.moodletPrimary, .moodletAccent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 100, height: 100)
                    .overlay(
                        Text("🌱")
                            .font(.system(size: 50))
                    )

                VStack(spacing: 8) {
                    Text("Moodlet")
                        .font(.title)
                        .fontWeight(.bold)

                    Text("Your Mood-Reflecting Companion")
                        .font(.subheadline)
                        .foregroundStyle(Color.moodletTextSecondary)

                    Text("Version \(AppInfo.versionString)")
                        .font(.caption)
                        .foregroundStyle(Color.moodletTextTertiary)
                }

                VStack(alignment: .leading, spacing: MoodletTheme.spacing) {
                    Text("About")
                        .font(.headline)

                    Text("Moodlet is a mood-tracking and journaling app featuring a stylized animal companion that reflects your emotional patterns back to you. Unlike habit-tracking apps that reward task completion, Moodlet rewards self-awareness — the act of checking in, adding context, and reflecting.")
                        .font(.subheadline)
                        .foregroundStyle(Color.moodletTextSecondary)

                    Text("Check in with yourself. Your Moodlet reflects how you're really doing.")
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(Color.moodletPrimary)
                }
                .padding()
                .background(Color.moodletSurface)
                .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
            }
            .padding()
        }
        .background(Color.moodletBackground)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Companion Customization View

struct CompanionCustomizationView: View {
    let companion: Companion
    @State private var editedName: String = ""
    @State private var editedPronouns: Pronouns = .they

    var body: some View {
        List {
            Section {
                TextField("Name", text: $editedName)
            } header: {
                Text("Name")
            }

            Section {
                Picker("Pronouns", selection: $editedPronouns) {
                    ForEach(Pronouns.allCases) { pronoun in
                        Text(pronoun.displayName).tag(pronoun)
                    }
                }
            } header: {
                Text("Pronouns")
            }

            Section {
                HStack {
                    Text("Species")
                    Spacer()
                    Text(companion.species.displayName)
                        .foregroundStyle(Color.moodletTextSecondary)
                }

                HStack {
                    Text("Created")
                    Spacer()
                    Text(companion.createdAt.relativeDescription)
                        .foregroundStyle(Color.moodletTextSecondary)
                }
            } header: {
                Text("Info")
            }
        }
        .navigationTitle("Customize")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            editedName = companion.name
            editedPronouns = companion.pronouns
        }
    }
}

// MARK: - Premium View

struct PremiumView: View {
    private var storeManager = StoreKitManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: MoodletTheme.largeSpacing) {
                VStack(spacing: MoodletTheme.spacing) {
                    Image(systemName: "flask.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(Color.moodletPrimary)

                    Text("Moodlet Premium")
                        .font(.title)
                        .fontWeight(.bold)

                    if storeManager.isPremium {
                        Text(storeManager.statusDescription)
                            .font(.subheadline)
                            .foregroundStyle(Color.moodletPrimary)

                        if !storeManager.hasLifetimeUnlock,
                           let expiration = storeManager.formattedExpirationDate() {
                            Text("Renews or ends \(expiration)")
                                .font(.caption)
                                .foregroundStyle(Color.moodletTextSecondary)
                        }
                    } else {
                        Text("Find out what changes your mood, one small experiment at a time.")
                            .font(.subheadline)
                            .foregroundStyle(Color.moodletTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                }

                PremiumFeatureList()

                if storeManager.isPremium {
                    if !storeManager.hasLifetimeUnlock {
                        Link("Manage Subscription", destination: AppLinks.manageSubscriptions)
                            .font(.subheadline.weight(.semibold))
                    }
                    HStack(spacing: 16) {
                        Link("Terms of Use", destination: AppLinks.terms)
                        Link("Privacy Policy", destination: AppLinks.privacy)
                    }
                    .font(.caption)
                } else {
                    PaywallPurchaseSection()
                }
            }
            .padding()
        }
        .background(Color.moodletBackground)
        .navigationTitle("Premium")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [
            Companion.self,
            MoodEntry.self,
            UserProfile.self,
            Accessory.self,
            Background.self,
            MoodExperiment.self
        ], inMemory: true)
}
