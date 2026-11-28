//
//  MoodExperimentAnalyzer.swift
//  Moodlet
//
//  The maths behind "What changes your mood" (premium).
//
//  Ported from ../moodly/Moodly/Analytics/CorrelationCalculator.swift (average
//  mood with vs without a tag, minimum-sample thresholds, "good day" share)
//  and SuggestionEngine.swift (filter by thresholds, rank, top 3), adapted to
//  Moodlet's 5-word mood scale and to whole days rather than single entries.
//
//  Wording rule: every sentence describes a pattern in the user's own
//  check-ins. Nothing here says a change *caused* a mood, or promises the app
//  improves anyone's mental health.
//

import Foundation

// MARK: - Inputs

/// A plain snapshot of a mood entry, so the maths can run without SwiftData.
struct MoodSample: Equatable {
    let date: Date
    /// 1 (sad) ... 5 (happy), from `Mood.numericValue`.
    let score: Double
    let tags: [String]

    init(date: Date, score: Double, tags: [String] = []) {
        self.date = date
        self.score = score
        self.tags = tags
    }

    init(entry: MoodEntry) {
        self.init(
            date: entry.timestamp,
            score: Double(entry.mood.numericValue),
            tags: entry.activityTags + entry.peopleTags
        )
    }
}

/// One calendar day of check-ins: the average mood and every tag used that day.
struct MoodDay: Equatable {
    let day: Date
    let averageScore: Double
    let tags: Set<String>
}

// MARK: - Thresholds

enum ExperimentThresholds {
    /// Ideas from logs need at least this many entries overall
    /// (moodly: minimumTotalEntries = 10).
    static let minimumEntriesForIdeas = 10
    /// ...and the tag must appear on, and be absent from, at least this many days
    /// (moodly: minimumActivityObservations = 3).
    static let minimumDaysPerSide = 3
    /// Only look this far back for ideas.
    static let ideasLookbackDays = 90
    /// A gap smaller than this (on a 1-5 scale) is reported as no clear difference.
    static let meaningfulDifference = 0.3
    /// A "good day" averages Content (4) or better (moodly: mood >= 4).
    static let goodDayScore = 4.0

    /// Experiment results need at least this many "did it" days with a mood logged...
    static let minimumDidDays = 4
    /// ...and this many comparison days.
    static let minimumComparisonDays = 3
    /// Days before the start used as the "before" comparison.
    static let baselineDays = 14

    static let allowedLengths = [7, 14]
}

// MARK: - Ideas from logs

struct MoodIdea: Equatable, Identifiable {
    let tagId: String
    let averageWith: Double
    let averageWithout: Double
    let daysWith: Int
    let daysWithout: Int
    /// Share of days with the tag that averaged Content or better.
    let goodDayShare: Double

    var id: String { tagId }
    var difference: Double { averageWith - averageWithout }

    func description(tagName: String) -> String {
        "Your mood has averaged \(ExperimentFormat.score(averageWith)) on days with \(tagName), and \(ExperimentFormat.score(averageWithout)) on other days (\(daysWith) days with it)."
    }
}

// MARK: - Experiment result

struct ExperimentResult: Equatable {
    enum Comparison: Equatable {
        /// Days during the experiment the user said they didn't make the change.
        case daysWithout
        /// Days with check-ins in the two weeks before the experiment.
        case before
    }

    enum Verdict: Equatable {
        case notEnoughData
        case higher
        case lower
        case noClearDifference
    }

    let didDays: Int
    let didAverage: Double?
    let didNotDays: Int
    let didNotAverage: Double?
    let baselineDays: Int
    let baselineAverage: Double?

    let comparison: Comparison?
    let verdict: Verdict

    var comparisonAverage: Double? {
        switch comparison {
        case .daysWithout: return didNotAverage
        case .before: return baselineAverage
        case nil: return nil
        }
    }

    var difference: Double? {
        guard let did = didAverage, let other = comparisonAverage else { return nil }
        return did - other
    }
}

// MARK: - Analyzer

struct MoodExperimentAnalyzer {
    var calendar: Calendar = .current

    /// Groups samples into calendar days (average mood, union of tags).
    func days(from samples: [MoodSample]) -> [MoodDay] {
        let grouped = Dictionary(grouping: samples) { calendar.startOfDay(for: $0.date) }
        return grouped.map { day, items in
            MoodDay(
                day: day,
                averageScore: items.map(\.score).reduce(0, +) / Double(items.count),
                tags: Set(items.flatMap(\.tags))
            )
        }
        .sorted { $0.day < $1.day }
    }

    // MARK: Ideas (port of CorrelationCalculator + SuggestionEngine)

    /// Tags whose days have tended to have a higher average mood.
    /// Empty until there is enough data to say anything.
    func ideas(
        from samples: [MoodSample],
        now: Date = Date(),
        excludedTags: Set<String> = MoodExperimentAnalyzer.notAChange,
        limit: Int = 3
    ) -> [MoodIdea] {
        let cutoff = calendar.date(byAdding: .day, value: -ExperimentThresholds.ideasLookbackDays, to: now) ?? now
        let recent = samples.filter { $0.date >= cutoff && $0.date <= now }
        guard recent.count >= ExperimentThresholds.minimumEntriesForIdeas else { return [] }

        let allDays = days(from: recent)
        let allTags = Set(allDays.flatMap(\.tags)).subtracting(excludedTags)

        let ideas: [MoodIdea] = allTags.compactMap { tag in
            let with = allDays.filter { $0.tags.contains(tag) }
            let without = allDays.filter { !$0.tags.contains(tag) }
            guard with.count >= ExperimentThresholds.minimumDaysPerSide,
                  without.count >= ExperimentThresholds.minimumDaysPerSide else { return nil }

            let averageWith = Self.average(with.map(\.averageScore))!
            let averageWithout = Self.average(without.map(\.averageScore))!
            let good = with.filter { $0.averageScore >= ExperimentThresholds.goodDayScore }.count

            let idea = MoodIdea(
                tagId: tag,
                averageWith: averageWith,
                averageWithout: averageWithout,
                daysWith: with.count,
                daysWithout: without.count,
                goodDayShare: Double(good) / Double(with.count)
            )
            return idea.difference >= ExperimentThresholds.meaningfulDifference ? idea : nil
        }

        return Array(
            ideas.sorted {
                if $0.difference != $1.difference { return $0.difference > $1.difference }
                if $0.daysWith != $1.daysWith { return $0.daysWith > $1.daysWith }
                return $0.tagId < $1.tagId
            }
            .prefix(limit)
        )
    }

    /// Tags that describe circumstances rather than something you can try.
    static let notAChange: Set<String> = ["weather_good", "weather_bad"]

    // MARK: Experiment result

    func result(
        doneDays: [Date],
        notDoneDays: [Date],
        startDate: Date,
        samples: [MoodSample]
    ) -> ExperimentResult {
        let byDay = Dictionary(uniqueKeysWithValues: days(from: samples).map { ($0.day, $0.averageScore) })

        func scores(for dates: [Date]) -> [Double] {
            Set(dates.map { calendar.startOfDay(for: $0) }).compactMap { byDay[$0] }
        }

        let did = scores(for: doneDays)
        let didNot = scores(for: notDoneDays)

        let start = calendar.startOfDay(for: startDate)
        let baselineStart = calendar.date(byAdding: .day, value: -ExperimentThresholds.baselineDays, to: start) ?? start
        let baseline = byDay.filter { $0.key >= baselineStart && $0.key < start }.map(\.value)

        let comparison: ExperimentResult.Comparison?
        if didNot.count >= ExperimentThresholds.minimumComparisonDays {
            comparison = .daysWithout
        } else if baseline.count >= ExperimentThresholds.minimumComparisonDays {
            comparison = .before
        } else {
            comparison = nil
        }

        let didAverage = Self.average(did)
        let comparisonAverage: Double? = {
            switch comparison {
            case .daysWithout: return Self.average(didNot)
            case .before: return Self.average(baseline)
            case nil: return nil
            }
        }()

        let verdict: ExperimentResult.Verdict
        if did.count < ExperimentThresholds.minimumDidDays || comparison == nil {
            verdict = .notEnoughData
        } else if let a = didAverage, let b = comparisonAverage {
            let diff = a - b
            if diff >= ExperimentThresholds.meaningfulDifference {
                verdict = .higher
            } else if diff <= -ExperimentThresholds.meaningfulDifference {
                verdict = .lower
            } else {
                verdict = .noClearDifference
            }
        } else {
            verdict = .notEnoughData
        }

        return ExperimentResult(
            didDays: did.count,
            didAverage: didAverage,
            didNotDays: didNot.count,
            didNotAverage: Self.average(didNot),
            baselineDays: baseline.count,
            baselineAverage: Self.average(baseline),
            comparison: comparison,
            verdict: verdict
        )
    }

    static func average(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}

// MARK: - Wording

enum ExperimentFormat {
    /// "3.9"
    static func score(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    static func headline(for result: ExperimentResult, change: String) -> String {
        let change = "“\(change)”"
        let other: String
        switch result.comparison {
        case .daysWithout: other = "on days you didn't"
        case .before: other = "in the two weeks before you started"
        case nil: other = ""
        }

        switch result.verdict {
        case .notEnoughData:
            return "Not enough check-ins to see a pattern yet."
        case .higher:
            return "Your mood was higher on days you did \(change) than \(other)."
        case .lower:
            return "Your mood was lower on days you did \(change) than \(other)."
        case .noClearDifference:
            return "No clear difference on days you did \(change)."
        }
    }

    static func detail(for result: ExperimentResult) -> String {
        switch result.verdict {
        case .notEnoughData:
            let needDid = max(0, ExperimentThresholds.minimumDidDays - result.didDays)
            let otherDays = max(result.didNotDays, result.baselineDays)
            let needOther = max(0, ExperimentThresholds.minimumComparisonDays - otherDays)
            var parts: [String] = []
            if needDid > 0 { parts.append("\(needDid) more \(needDid == 1 ? "day" : "days") you did it") }
            if needOther > 0 { parts.append("\(needOther) more \(needOther == 1 ? "day" : "days") you didn't") }
            let need = parts.isEmpty ? "a few more check-ins" : parts.joined(separator: " and ")
            return "To compare, Moodlet needs \(need), each with a mood logged. Days only count when you've checked in."
        case .higher, .lower, .noClearDifference:
            guard let did = result.didAverage, let other = result.comparisonAverage else { return "" }
            let otherLabel = result.comparison == .before ? "in the two weeks before" : "on days you didn't"
            let otherCount = result.comparison == .before ? result.baselineDays : result.didNotDays
            return "Your mood averaged \(score(did)) out of 5 on the \(result.didDays) days you did it, and \(score(other)) \(otherLabel) (\(otherCount) days)."
        }
    }

    /// Shown with every result.
    static let caveat = "This is a pattern in your own check-ins, not proof of cause. Sleep, weather, stress and plenty else move mood too. Running it again, or for longer, makes a pattern easier to trust."
}
