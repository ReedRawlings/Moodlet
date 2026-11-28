//
//  MoodExperiment.swift
//  Moodlet
//
//  A "what changes your mood" experiment: one small change, tried for
//  7 or 14 days, with a yes/no answer per day. (Added in SchemaV3.)
//
//  Every property has a default and there is no @Attribute(.unique), so this
//  model is already CloudKit-compatible if sync is enabled later.
//

import Foundation
import SwiftData

@Model
final class MoodExperiment {
    var id: UUID = UUID()
    /// The change being tried, in the user's words, e.g. "10-minute walk".
    var title: String = ""
    /// Activity or people tag id when the idea came from the user's logs.
    var sourceTagId: String?
    /// Start of the first day of the experiment.
    var startDate: Date = Date()
    /// 7 or 14.
    var lengthDays: Int = 7
    /// Set when the user stops early or closes out a finished experiment.
    var endedAt: Date?
    /// Days (start of day) the user said they made the change.
    var doneDays: [Date] = []
    /// Days (start of day) the user said they didn't.
    var notDoneDays: [Date] = []
    var createdAt: Date = Date()

    init(title: String, sourceTagId: String? = nil, lengthDays: Int, startDate: Date = Date()) {
        self.id = UUID()
        self.title = title
        self.sourceTagId = sourceTagId
        self.lengthDays = lengthDays
        self.startDate = Calendar.current.startOfDay(for: startDate)
        self.endedAt = nil
        self.doneDays = []
        self.notDoneDays = []
        self.createdAt = Date()
    }

    // MARK: - Dates

    /// Start of the day after the last experiment day.
    var scheduledEndDate: Date {
        Calendar.current.date(byAdding: .day, value: lengthDays, to: startDate) ?? startDate
    }

    /// The day the experiment actually stopped (early stop or schedule).
    var effectiveEndDate: Date {
        guard let endedAt else { return scheduledEndDate }
        let endedDayAfter = Calendar.current.date(
            byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: endedAt)
        ) ?? endedAt
        return min(endedDayAfter, scheduledEndDate)
    }

    /// Still collecting answers.
    func isRunning(now: Date = Date()) -> Bool {
        endedAt == nil && now < scheduledEndDate
    }

    /// Ended early or reached the end of its schedule.
    func isFinished(now: Date = Date()) -> Bool {
        !isRunning(now: now)
    }

    /// 1-based day number for a date, or nil if outside the experiment.
    func dayNumber(for date: Date = Date()) -> Int? {
        let day = Calendar.current.startOfDay(for: date)
        guard day >= startDate, day < scheduledEndDate else { return nil }
        let days = Calendar.current.dateComponents([.day], from: startDate, to: day).day ?? 0
        return days + 1
    }

    // MARK: - Daily answers

    /// true = did it, false = didn't, nil = not answered.
    func answer(for date: Date) -> Bool? {
        let calendar = Calendar.current
        if doneDays.contains(where: { calendar.isDate($0, inSameDayAs: date) }) { return true }
        if notDoneDays.contains(where: { calendar.isDate($0, inSameDayAs: date) }) { return false }
        return nil
    }

    /// Records (or clears, with nil) the answer for a day inside the experiment.
    func setAnswer(_ didIt: Bool?, for date: Date) {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        guard dayNumber(for: day) != nil else { return }
        doneDays.removeAll { calendar.isDate($0, inSameDayAs: day) }
        notDoneDays.removeAll { calendar.isDate($0, inSameDayAs: day) }
        switch didIt {
        case true?: doneDays.append(day)
        case false?: notDoneDays.append(day)
        case nil: break
        }
    }
}
