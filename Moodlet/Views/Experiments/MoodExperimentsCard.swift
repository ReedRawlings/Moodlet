//
//  MoodExperimentsCard.swift
//  Moodlet
//
//  Entry point on the Insights tab, and the daily yes/no prompt shown in the
//  mood check-in while an experiment runs.
//

import SwiftUI
import SwiftData

struct MoodExperimentsCard: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MoodExperiment.startDate, order: .reverse) private var experiments: [MoodExperiment]
    @State private var showingUpgrade = false

    private var storeManager = StoreKitManager.shared

    private var current: MoodExperiment? {
        experiments.first { $0.endedAt == nil }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MoodletTheme.spacing) {
            HStack(spacing: MoodletTheme.smallSpacing) {
                Image(systemName: "flask.fill")
                    .foregroundStyle(Color.moodletPrimary)
                Text("What changes your mood?")
                    .font(.headline)
                    .foregroundStyle(Color.moodletTextPrimary)
                Spacer()
                if !storeManager.isPremium {
                    Text("Premium")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.moodletAccent)
                        .clipShape(Capsule())
                }
            }

            if storeManager.isPremium {
                premiumContent
            } else {
                Text("Try one small change for a week or two and see how your mood compared on days you did it.")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextSecondary)
                Button {
                    showingUpgrade = true
                } label: {
                    Text("See Premium")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.moodletPrimary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.smallCornerRadius))
                }
            }
        }
        .padding()
        .background(Color.moodletSurface)
        .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.cornerRadius))
        .sheet(isPresented: $showingUpgrade) {
            UpgradeSheet()
        }
    }

    @ViewBuilder
    private var premiumContent: some View {
        if let experiment = current, experiment.isRunning() {
            VStack(alignment: .leading, spacing: 4) {
                Text(experiment.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.moodletTextPrimary)
                if let day = experiment.dayNumber() {
                    Text("Day \(day) of \(experiment.lengthDays) · Did you do it today?")
                        .font(.caption)
                        .foregroundStyle(Color.moodletTextSecondary)
                }
            }
            ExperimentAnswerButtons(answer: experiment.answer(for: Date())) { answer in
                experiment.setAnswer(answer, for: Date())
                try? modelContext.save()
            }
            openLink(title: "See experiment")
        } else if let experiment = current {
            Text("“\(experiment.title)” has finished. Your result is ready.")
                .font(.subheadline)
                .foregroundStyle(Color.moodletTextSecondary)
            openLink(title: "See result")
        } else {
            Text("Pick one small change, try it for 7 or 14 days, and compare.")
                .font(.subheadline)
                .foregroundStyle(Color.moodletTextSecondary)
            openLink(title: "Start an experiment")
        }
    }

    private func openLink(title: String) -> some View {
        NavigationLink {
            ExperimentsView()
        } label: {
            HStack {
                Text(title).fontWeight(.semibold)
                Spacer()
                Image(systemName: "chevron.right")
            }
            .font(.subheadline)
            .foregroundStyle(Color.moodletPrimary)
        }
    }
}

/// Shown inside the mood check-in while an experiment runs (premium only).
struct ExperimentCheckInPrompt: View {
    let experiment: MoodExperiment
    @Binding var answer: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: MoodletTheme.smallSpacing) {
            Text("Today's experiment")
                .font(.caption)
                .foregroundStyle(Color.moodletTextTertiary)
            Text(experiment.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.moodletTextPrimary)
            Text("Did you do it today?")
                .font(.subheadline)
                .foregroundStyle(Color.moodletTextSecondary)
            ExperimentAnswerButtons(answer: answer) { answer = $0 }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.moodletPrimary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: MoodletTheme.smallCornerRadius))
    }
}
