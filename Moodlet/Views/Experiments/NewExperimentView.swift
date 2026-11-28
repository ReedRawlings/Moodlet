//
//  NewExperimentView.swift
//  Moodlet
//
//  Pick one small change and a length (premium).
//

import SwiftUI
import SwiftData

enum TagNames {
    /// Display name for an activity or people tag id, including custom ones.
    static func name(for id: String, profile: UserProfile?) -> String {
        if let activity = ActivityOption.find(byId: id) { return activity.name }
        if let person = PeopleOption.find(byId: id) { return person.name }
        if let custom = profile?.customActivities.first(where: { $0.id == id }) { return custom.name }
        if let custom = profile?.customPeople.first(where: { $0.id == id }) { return custom.name }
        return id.replacingOccurrences(of: "_", with: " ").capitalized
    }
}

enum ExperimentStarters {
    /// Small, everyday changes. No health promises attached.
    static let ideas: [String] = [
        "Take a 10-minute walk",
        "Get outside in daylight",
        "Phone out of the bedroom",
        "Text or call a friend",
        "No caffeine after noon",
        "Five minutes of stretching",
        "Lights out by 11"
    ]
}

struct NewExperimentView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var entries: [MoodEntry]
    @Query private var profiles: [UserProfile]
    @Query private var experiments: [MoodExperiment]

    @State private var title: String = ""
    @State private var sourceTagId: String?
    @State private var lengthDays: Int = 7

    private let analyzer = MoodExperimentAnalyzer()

    private var ideas: [MoodIdea] {
        analyzer.ideas(from: entries.map(MoodSample.init(entry:)))
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Pick one small change. Try it for a week or two, keep checking in as usual, and Moodlet will compare your mood on days you did it with days you didn't.")
                        .font(.subheadline)
                        .foregroundStyle(Color.moodletTextSecondary)
                }

                Section {
                    if ideas.isEmpty {
                        Text("Ideas show up here once you've logged at least \(ExperimentThresholds.minimumEntriesForIdeas) check-ins with activities or people, and one of them lines up with better-mood days.")
                            .font(.footnote)
                            .foregroundStyle(Color.moodletTextSecondary)
                    } else {
                        ForEach(ideas) { idea in
                            let name = TagNames.name(for: idea.tagId, profile: profiles.first)
                            choiceRow(
                                title: name,
                                detail: idea.description(tagName: name),
                                isSelected: sourceTagId == idea.tagId && title == name
                            ) {
                                title = name
                                sourceTagId = idea.tagId
                            }
                        }
                    }
                } header: {
                    Text("Ideas from your logs")
                } footer: {
                    if !ideas.isEmpty {
                        Text("These are patterns, not causes. An experiment is how you find out more.")
                    }
                }

                Section {
                    ForEach(ExperimentStarters.ideas, id: \.self) { idea in
                        choiceRow(title: idea, detail: nil, isSelected: title == idea && sourceTagId == nil) {
                            title = idea
                            sourceTagId = nil
                        }
                    }
                } header: {
                    Text("Or try one of these")
                }

                Section {
                    TextField("Describe one small change", text: $title, axis: .vertical)
                        .onChange(of: title) { _, newValue in
                            if let tag = sourceTagId,
                               newValue != TagNames.name(for: tag, profile: profiles.first) {
                                sourceTagId = nil
                            }
                        }
                } header: {
                    Text("Your change")
                }

                Section {
                    Picker("Length", selection: $lengthDays) {
                        ForEach(ExperimentThresholds.allowedLengths, id: \.self) { days in
                            Text("\(days) days").tag(days)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("How long?")
                } footer: {
                    Text("Longer gives a clearer picture. Each time you check in, Moodlet will ask whether you did it that day.")
                }

                Section {
                    Button {
                        start()
                    } label: {
                        Text("Start experiment")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(trimmedTitle.isEmpty)
                }
            }
            .navigationTitle("New Experiment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func choiceRow(title: String, detail: String?, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .foregroundStyle(Color.moodletTextPrimary)
                    if let detail {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(Color.moodletTextSecondary)
                    }
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.moodletPrimary)
                }
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func start() {
        let now = Date()
        // Only one experiment at a time: close out any that are still open.
        for experiment in experiments where experiment.endedAt == nil {
            experiment.endedAt = min(now, experiment.scheduledEndDate)
        }
        let experiment = MoodExperiment(
            title: trimmedTitle,
            sourceTagId: sourceTagId,
            lengthDays: lengthDays,
            startDate: now
        )
        modelContext.insert(experiment)
        try? modelContext.save()
        dismiss()
    }
}
