//
//  ExperimentsView.swift
//  Moodlet
//
//  "What changes your mood" (premium): the current experiment, its result,
//  and past experiments.
//

import SwiftUI
import SwiftData

struct ExperimentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MoodExperiment.startDate, order: .reverse) private var experiments: [MoodExperiment]
    @Query(sort: \MoodEntry.timestamp) private var entries: [MoodEntry]

    @State private var showingNewExperiment = false
    @State private var confirmStop = false

    private var storeManager = StoreKitManager.shared

    /// The open experiment: running, or finished but not yet closed out.
    private var current: MoodExperiment? {
        experiments.first { $0.endedAt == nil }
    }

    private var past: [MoodExperiment] {
        experiments.filter { $0.endedAt != nil }
    }

    private var samples: [MoodSample] {
        entries.map(MoodSample.init(entry:))
    }

    var body: some View {
        Group {
            if storeManager.isPremium {
                content
            } else {
                ScrollView {
                    VStack(spacing: MoodletTheme.largeSpacing) {
                        PremiumFeatureList()
                        PaywallPurchaseSection()
                    }
                    .padding()
                }
                .background(Color.moodletBackground)
            }
        }
        .navigationTitle("Mood Experiments")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingNewExperiment) {
            NewExperimentView()
        }
    }

    private var content: some View {
        List {
            if let experiment = current {
                currentSection(experiment)
            } else {
                Section {
                    VStack(alignment: .leading, spacing: MoodletTheme.smallSpacing) {
                        Text("What changes your mood?")
                            .font(.headline)
                        Text("Pick one small change and try it for 7 or 14 days. Keep checking in as usual, and Moodlet will show how your mood compared on days you did it and days you didn't.")
                            .font(.subheadline)
                            .foregroundStyle(Color.moodletTextSecondary)
                    }
                    .padding(.vertical, 4)

                    Button {
                        showingNewExperiment = true
                    } label: {
                        Label("Start an experiment", systemImage: "plus.circle.fill")
                            .fontWeight(.semibold)
                    }
                }
            }

            if !past.isEmpty {
                Section {
                    ForEach(past) { experiment in
                        NavigationLink {
                            ExperimentDetailView(experiment: experiment)
                        } label: {
                            PastExperimentRow(
                                experiment: experiment,
                                result: result(for: experiment)
                            )
                        }
                    }
                    .onDelete(perform: deletePast)
                } header: {
                    Text("Past experiments")
                }
            }

            Section {
                NavigationLink {
                    CrisisResourcesView()
                } label: {
                    Text("Having a hard time? Get help now")
                        .font(.footnote)
                }
            } footer: {
                Text("Experiments show patterns in your own check-ins. They aren't medical advice.")
            }
        }
        .confirmationDialog("Stop this experiment early?", isPresented: $confirmStop, titleVisibility: .visible) {
            Button("Stop and see results", role: .destructive) {
                current?.endedAt = Date()
                try? modelContext.save()
            }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("Your answers so far are kept.")
        }
    }

    @ViewBuilder
    private func currentSection(_ experiment: MoodExperiment) -> some View {
        let running = experiment.isRunning()
        let result = result(for: experiment)

        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(experiment.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.moodletTextPrimary)
                Text(statusLine(for: experiment))
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextSecondary)
            }
            .padding(.vertical, 4)

            if running {
                VStack(alignment: .leading, spacing: MoodletTheme.smallSpacing) {
                    Text("Did you do it today?")
                        .font(.subheadline.weight(.medium))
                    ExperimentAnswerButtons(answer: experiment.answer(for: Date())) { answer in
                        experiment.setAnswer(answer, for: Date())
                        try? modelContext.save()
                    }
                }
                .padding(.vertical, 4)
            }

            ExperimentResultCard(result: result, change: experiment.title, isFinal: !running)

            NavigationLink {
                ExperimentDaysView(experiment: experiment)
            } label: {
                Text("Your days (\(experiment.doneDays.count) yes, \(experiment.notDoneDays.count) no)")
            }

            if running {
                Button("Stop early") { confirmStop = true }
                    .foregroundStyle(Color.moodletTextSecondary)
            } else {
                Button {
                    let again = MoodExperiment(title: experiment.title, sourceTagId: experiment.sourceTagId, lengthDays: experiment.lengthDays)
                    experiment.endedAt = min(Date(), experiment.scheduledEndDate)
                    modelContext.insert(again)
                    try? modelContext.save()
                } label: {
                    Label("Run it again", systemImage: "arrow.clockwise")
                }
                Button {
                    experiment.endedAt = min(Date(), experiment.scheduledEndDate)
                    try? modelContext.save()
                    showingNewExperiment = true
                } label: {
                    Label("Try something else", systemImage: "plus.circle")
                }
                Button("Done") {
                    experiment.endedAt = min(Date(), experiment.scheduledEndDate)
                    try? modelContext.save()
                }
            }
        } header: {
            Text(running ? "Running now" : "Finished")
        }
    }

    private func statusLine(for experiment: MoodExperiment) -> String {
        if experiment.isRunning(), let day = experiment.dayNumber() {
            return "Day \(day) of \(experiment.lengthDays)"
        }
        return "\(experiment.lengthDays)-day experiment, finished"
    }

    private func result(for experiment: MoodExperiment) -> ExperimentResult {
        MoodExperimentAnalyzer().result(
            doneDays: experiment.doneDays,
            notDoneDays: experiment.notDoneDays,
            startDate: experiment.startDate,
            samples: samples
        )
    }

    private func deletePast(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(past[index])
        }
        try? modelContext.save()
    }
}

// MARK: - Answer Buttons

struct ExperimentAnswerButtons: View {
    let answer: Bool?
    let onChange: (Bool?) -> Void

    var body: some View {
        HStack(spacing: MoodletTheme.smallSpacing) {
            button(title: "Yes", value: true)
            button(title: "Not today", value: false)
        }
    }

    private func button(title: String, value: Bool) -> some View {
        let selected = answer == value
        return Button {
            // Tapping the selected answer again clears it
            onChange(selected ? nil : value)
        } label: {
            Text(title)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(selected ? Color.moodletPrimary : Color.moodletSurface)
                .foregroundStyle(selected ? .white : Color.moodletTextPrimary)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(selected ? Color.clear : Color.moodletPrimary.opacity(0.3), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Result Card

struct ExperimentResultCard: View {
    let result: ExperimentResult
    let change: String
    let isFinal: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: MoodletTheme.smallSpacing) {
            Text(isFinal ? "Result" : "So far")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.moodletTextTertiary)
                .textCase(.uppercase)

            Text(ExperimentFormat.headline(for: result, change: change))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.moodletTextPrimary)

            Text(ExperimentFormat.detail(for: result))
                .font(.subheadline)
                .foregroundStyle(Color.moodletTextSecondary)

            if result.verdict != .notEnoughData {
                comparisonBars
                Text(ExperimentFormat.caveat)
                    .font(.caption)
                    .foregroundStyle(Color.moodletTextTertiary)
            }
        }
        .padding(.vertical, 4)
    }

    private var comparisonBars: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let did = result.didAverage {
                bar(label: "Days you did it", value: did, color: .moodletPrimary)
            }
            if let other = result.comparisonAverage {
                bar(
                    label: result.comparison == .before ? "Two weeks before" : "Days you didn't",
                    value: other,
                    color: .moodletAccent
                )
            }
        }
        .padding(.vertical, 4)
    }

    private func bar(label: String, value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).font(.caption)
                Spacer()
                Text("\(ExperimentFormat.score(value)) / 5").font(.caption.monospacedDigit())
            }
            .foregroundStyle(Color.moodletTextSecondary)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.15))
                    Capsule().fill(color).frame(width: proxy.size.width * CGFloat(value / 5))
                }
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Past Row

struct PastExperimentRow: View {
    let experiment: MoodExperiment
    let result: ExperimentResult

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(experiment.title)
                .foregroundStyle(Color.moodletTextPrimary)
            Text(summary)
                .font(.caption)
                .foregroundStyle(Color.moodletTextSecondary)
        }
    }

    private var summary: String {
        let date = experiment.startDate.formatted(date: .abbreviated, time: .omitted)
        let outcome: String
        switch result.verdict {
        case .notEnoughData: outcome = "Not enough check-ins"
        case .higher: outcome = "Mood higher on days you did it"
        case .lower: outcome = "Mood lower on days you did it"
        case .noClearDifference: outcome = "No clear difference"
        }
        return "Started \(date) · \(outcome)"
    }
}

// MARK: - Detail (past experiment)

struct ExperimentDetailView: View {
    let experiment: MoodExperiment
    @Query(sort: \MoodEntry.timestamp) private var entries: [MoodEntry]

    var body: some View {
        List {
            Section {
                Text(experiment.title)
                    .font(.title3.weight(.semibold))
                Text("\(experiment.lengthDays)-day experiment, started \(experiment.startDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextSecondary)
            }
            Section {
                ExperimentResultCard(
                    result: MoodExperimentAnalyzer().result(
                        doneDays: experiment.doneDays,
                        notDoneDays: experiment.notDoneDays,
                        startDate: experiment.startDate,
                        samples: entries.map(MoodSample.init(entry:))
                    ),
                    change: experiment.title,
                    isFinal: true
                )
            }
            Section {
                NavigationLink("Your days") {
                    ExperimentDaysView(experiment: experiment)
                }
            }
        }
        .navigationTitle("Experiment")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Days (edit daily answers)

struct ExperimentDaysView: View {
    @Environment(\.modelContext) private var modelContext
    let experiment: MoodExperiment

    private var days: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lastDay = calendar.date(byAdding: .day, value: -1, to: experiment.effectiveEndDate) ?? experiment.startDate
        let end = min(today, lastDay)
        var result: [Date] = []
        var day = experiment.startDate
        while day <= end {
            result.append(day)
            day = calendar.date(byAdding: .day, value: 1, to: day) ?? end.addingTimeInterval(86_400)
        }
        return result.reversed()
    }

    var body: some View {
        List {
            Section {
                ForEach(days, id: \.self) { day in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(day.formatted(.dateTime.weekday(.wide).day().month()))
                            .font(.subheadline.weight(.medium))
                        ExperimentAnswerButtons(answer: experiment.answer(for: day)) { answer in
                            experiment.setAnswer(answer, for: day)
                            try? modelContext.save()
                        }
                    }
                    .padding(.vertical, 4)
                }
            } footer: {
                Text("Missed a day? You can fill it in here. A day only counts toward the result if you also logged a mood that day.")
            }
        }
        .navigationTitle("Your Days")
        .navigationBarTitleDisplayMode(.inline)
    }
}
