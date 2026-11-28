//
//  MoodExperimentAnalyzerTests.swift
//  MoodletTests
//

import XCTest
@testable import Moodlet

final class MoodExperimentAnalyzerTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
    private lazy var analyzer = MoodExperimentAnalyzer(calendar: calendar)
    private lazy var start = calendar.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 0))!

    private func day(_ offset: Int, hour: Int = 12) -> Date {
        calendar.date(byAdding: DateComponents(day: offset, hour: hour), to: start)!
    }

    // MARK: - Days

    func testEntriesOnTheSameDayAreAveraged() {
        let days = analyzer.days(from: [
            MoodSample(date: day(0, hour: 9), score: 5, tags: ["exercise"]),
            MoodSample(date: day(0, hour: 20), score: 3, tags: ["work"]),
            MoodSample(date: day(1), score: 2)
        ])
        XCTAssertEqual(days.count, 2)
        XCTAssertEqual(days[0].averageScore, 4)
        XCTAssertEqual(days[0].tags, ["exercise", "work"])
    }

    // MARK: - Experiment results

    func testNotEnoughDataBelowThresholds() {
        let samples = (0..<3).map { MoodSample(date: day($0), score: 5) }
        let result = analyzer.result(
            doneDays: (0..<3).map { day($0) },
            notDoneDays: [],
            startDate: start,
            samples: samples
        )
        XCTAssertEqual(result.verdict, .notEnoughData)
        XCTAssertEqual(result.didDays, 3)
        XCTAssertTrue(ExperimentFormat.detail(for: result).contains("1 more day you did it"))
        XCTAssertTrue(ExperimentFormat.detail(for: result).contains("3 more days you didn't"))
    }

    func testDaysWithoutAMoodLogDontCount() {
        // Four "yes" answers, but only two of those days have a mood logged.
        let samples = [MoodSample(date: day(0), score: 5), MoodSample(date: day(1), score: 5)]
            + (4..<7).map { MoodSample(date: day($0), score: 2) }
        let result = analyzer.result(
            doneDays: (0..<4).map { day($0) },
            notDoneDays: (4..<7).map { day($0) },
            startDate: start,
            samples: samples
        )
        XCTAssertEqual(result.didDays, 2)
        XCTAssertEqual(result.verdict, .notEnoughData)
    }

    func testHigherOnDaysYouDidIt() {
        let samples = (0..<4).map { MoodSample(date: day($0), score: 4.5) }
            + (4..<7).map { MoodSample(date: day($0), score: 3) }
        let result = analyzer.result(
            doneDays: (0..<4).map { day($0) },
            notDoneDays: (4..<7).map { day($0) },
            startDate: start,
            samples: samples
        )
        XCTAssertEqual(result.verdict, .higher)
        XCTAssertEqual(result.comparison, .daysWithout)
        XCTAssertEqual(result.difference ?? 0, 1.5, accuracy: 0.001)
        let headline = ExperimentFormat.headline(for: result, change: "Walk")
        XCTAssertEqual(headline, "Your mood was higher on days you did “Walk” than on days you didn't.")
    }

    func testSmallGapIsNoClearDifference() {
        let samples = (0..<4).map { MoodSample(date: day($0), score: 3.6) }
            + (4..<7).map { MoodSample(date: day($0), score: 3.4) }
        let result = analyzer.result(
            doneDays: (0..<4).map { day($0) },
            notDoneDays: (4..<7).map { day($0) },
            startDate: start,
            samples: samples
        )
        XCTAssertEqual(result.verdict, .noClearDifference)
    }

    func testLowerIsReported() {
        let samples = (0..<4).map { MoodSample(date: day($0), score: 2) }
            + (4..<7).map { MoodSample(date: day($0), score: 4) }
        let result = analyzer.result(
            doneDays: (0..<4).map { day($0) },
            notDoneDays: (4..<7).map { day($0) },
            startDate: start,
            samples: samples
        )
        XCTAssertEqual(result.verdict, .lower)
    }

    func testFallsBackToTwoWeeksBeforeWhenFewNoDays() {
        let before = (-10 ..< -5).map { MoodSample(date: day($0), score: 2) }
        let during = (0..<5).map { MoodSample(date: day($0), score: 4) }
        let result = analyzer.result(
            doneDays: (0..<5).map { day($0) },
            notDoneDays: [],
            startDate: start,
            samples: before + during
        )
        XCTAssertEqual(result.comparison, .before)
        XCTAssertEqual(result.baselineDays, 5)
        XCTAssertEqual(result.verdict, .higher)
        XCTAssertTrue(ExperimentFormat.headline(for: result, change: "X").hasSuffix("in the two weeks before you started."))
    }

    func testBaselineIgnoresDaysOlderThanTwoWeeks() {
        let old = (-30 ..< -20).map { MoodSample(date: day($0), score: 1) }
        let result = analyzer.result(doneDays: [], notDoneDays: [], startDate: start, samples: old)
        XCTAssertEqual(result.baselineDays, 0)
    }

    // MARK: - Ideas (port of CorrelationCalculator + SuggestionEngine)

    func testNoIdeasUnderTenEntries() {
        let samples = (0..<9).map { MoodSample(date: day($0), score: $0.isMultiple(of: 2) ? 5 : 2, tags: $0.isMultiple(of: 2) ? ["outdoors"] : []) }
        XCTAssertTrue(analyzer.ideas(from: samples, now: day(10)).isEmpty)
    }

    func testIdeasRankHigherAverageFirstAndSkipWeather() {
        var samples: [MoodSample] = []
        for i in 0..<12 {
            var tags: [String] = []
            var score = 2.0
            if i < 4 { tags = ["outdoors", "weather_good"]; score = 5 }
            else if i < 8 { tags = ["friends"]; score = 4 }
            samples.append(MoodSample(date: day(i), score: score, tags: tags))
        }
        let ideas = analyzer.ideas(from: samples, now: day(12))
        XCTAssertEqual(ideas.map(\.tagId), ["outdoors", "friends"])
        XCTAssertEqual(ideas[0].daysWith, 4)
        XCTAssertEqual(ideas[0].goodDayShare, 1)
        XCTAssertFalse(ideas.contains { $0.tagId == "weather_good" })
    }

    func testTagNeedsThreeDaysEachSide() {
        var samples: [MoodSample] = (0..<10).map { MoodSample(date: day($0), score: 3) }
        samples.append(MoodSample(date: day(10), score: 5, tags: ["creative"]))
        samples.append(MoodSample(date: day(11), score: 5, tags: ["creative"]))
        XCTAssertTrue(analyzer.ideas(from: samples, now: day(12)).isEmpty)
    }

    // MARK: - Experiment model

    func testAnswersStayInsideTheExperimentAndCanBeChanged() {
        let experiment = MoodExperiment(title: "Walk", lengthDays: 7, startDate: Date())
        let today = Date()
        experiment.setAnswer(true, for: today)
        XCTAssertEqual(experiment.answer(for: today), true)
        experiment.setAnswer(false, for: today)
        XCTAssertEqual(experiment.answer(for: today), false)
        XCTAssertEqual(experiment.doneDays.count, 0)
        experiment.setAnswer(nil, for: today)
        XCTAssertNil(experiment.answer(for: today))

        let outside = Calendar.current.date(byAdding: .day, value: 8, to: today)!
        experiment.setAnswer(true, for: outside)
        XCTAssertTrue(experiment.doneDays.isEmpty)
        XCTAssertTrue(experiment.isRunning())
        XCTAssertEqual(experiment.dayNumber(for: today), 1)
    }
}
