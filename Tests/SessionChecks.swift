import Foundation

@main
struct SessionChecks {
    static func main() throws {
        let start = Date(timeIntervalSince1970: 1000)
        func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }
        var session = Session(plan: CyclePlan(focus: 1, rest: 2, cycles: 3))
        session.toggle(at: start)
        session.toggle(at: at(8.25))
        assert(session.deadline == nil && session.remaining(at: at(100)) == 51.75)
        session.toggle(at: at(108.25))
        session.advance(to: at(160))
        assert(session.phase == .rest && session.cycle == 1 && session.remaining(at: at(160)) == 120)

        let snapshot = try JSONEncoder().encode(session)
        var restored = try JSONDecoder().decode(Session.self, from: snapshot)
        restored.advance(to: at(465))
        assert(restored.phase == .focus && restored.cycle == 3 && restored.remaining(at: at(465)) == 55)
        restored.advance(to: at(520))
        assert(restored.phase == .complete && restored.deadline == nil)
        restored.toggle(at: at(600))
        assert(restored.cycle == 1 && restored.phase == .focus && restored.remaining(at: at(600)) == 60)

        var single = Session(plan: CyclePlan(focus: 3, rest: 1, cycles: 1))
        single.toggle(at: start)
        single.advance(to: at(180))
        assert(single.phase == .complete && single.cycle == 1)

        var longSleep = Session()
        longSleep.toggle(at: start)
        longSleep.advance(to: at(86400))
        assert(longSleep.phase == .complete && longSleep.cycle == 4)
        assert(!CyclePlan(focus: 0).isValid && !CyclePlan(rest: 61).isValid && !CyclePlan(cycles: 25).isValid)
        var draft = CyclePlanDraft(CyclePlan())
        draft.focus = "105"
        draft.rest = "12"
        draft.cycles = "8"
        assert(draft.plan == CyclePlan(focus: 105, rest: 12, cycles: 8))
        for invalid in ["", "0", "181", "1.5", "abc", String(repeating: "9", count: 30)] {
            draft.focus = invalid
            assert(draft.plan == nil)
        }
        try checkCycleLimitAndSkip()
        checkDailyQuotes()
        try checkHistory()
        try checkChimes()
        print("Session, monthly streak, and daily quotation checks passed")
    }

    static func checkCycleLimitAndSkip() throws {
        let old = Data(#"{"focus":1,"rest":1,"cycles":2}"#.utf8)
        let plan = try JSONDecoder().decode(CyclePlan.self, from: old)
        assert(plan.limitsCycles)
        let start = Date(timeIntervalSince1970: 1000)
        var finite = Session(plan: plan)
        finite.toggle(at: start)
        assert(finite.advance(to: start.addingTimeInterval(60)).count == 1)
        let skip = start.addingTimeInterval(70)
        finite.skipBreak(at: skip)
        finite.skipBreak(at: skip.addingTimeInterval(1))
        assert(finite.phase == .focus && finite.cycle == 2 && finite.deadline == skip.addingTimeInterval(60))
        assert(finite.advance(to: skip.addingTimeInterval(60)).count == 1 && finite.phase == .complete)

        var draft = CyclePlanDraft(plan)
        draft.limitsCycles = false
        draft.cycles = ""
        var repeating = Session(plan: draft.plan!)
        assert(repeating.plan.cycles == 2 && !repeating.plan.limitsCycles)
        repeating.toggle(at: start)
        assert(repeating.advance(to: start.addingTimeInterval(540)).count == 5)
        assert(repeating.phase == .rest && repeating.cycle == 5)
        repeating.toggle(at: start.addingTimeInterval(545))
        assert(repeating.deadline == nil)
        repeating.skipBreak(at: start.addingTimeInterval(600))
        let restored = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(repeating))
        assert(!restored.plan.limitsCycles && restored.cycle == 6 && restored.phase == .focus)
        assert(restored.deadline == start.addingTimeInterval(660))
    }

    @MainActor
    static func checkChimes() throws {
        let suite = "PomodoroOverlayTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = Date()
        var session = Session(plan: CyclePlan(focus: 1, rest: 1, cycles: 2))
        session.toggle(at: start)
        func storeSession() throws {
            defaults.set(try JSONEncoder().encode(SavedTimer(session: session, history: FocusHistory())), forKey: "timer.v2")
        }
        try storeSession()
        var sounds = 0
        let model = TimerModel(defaults: defaults) { sounds += 1 }
        model.refresh(at: start.addingTimeInterval(59))
        assert(sounds == 0 && model.activeSound == .off)
        let originalDeadline = model.session.deadline
        model.setSoundSettings(SoundSettings(sound: .rain, volume: 0.25))
        assert(model.activeSound == .rain && model.session.deadline == originalDeadline)
        for (index, phase) in [Phase.rest, .focus, .complete].enumerated() {
            let end = start.addingTimeInterval(Double(index + 1) * 60)
            model.refresh(at: end)
            model.refresh(at: end)
            assert(sounds == index + 1 && model.session.phase == phase)
            assert(model.activeSound == (phase == .focus ? .rain : .off))
        }
        model.reset(session.plan)
        assert(model.activeSound == .off)
        model.toggle()
        assert(model.activeSound == .rain)
        model.setSoundSettings(SoundSettings(sound: .white, volume: 0.35))
        assert(model.activeSound == .white)
        model.toggle()
        assert(model.activeSound == .off)
        assert(sounds == 3)

        session = Session(plan: session.plan)
        session.toggle(at: start.addingTimeInterval(-3600))
        try storeSession()
        let restored = TimerModel(defaults: defaults) { sounds += 1 }
        assert(restored.session.phase == .complete && sounds == 3)
        assert(restored.soundSettings == SoundSettings(sound: .white, volume: 0.35))
        assert(restored.activeSound == .off)
    }

    static func checkDailyQuotes() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: year, month: month, day: day))!
        }
        let entries = DailyQuote.collection
        assert(entries.count == 366 && Set(entries.map(\.text)).count == 366)
        assert(entries.allSatisfy { !$0.text.isEmpty })
        for year in [2027, 2028] {
            var day = date(year, 1, 1)
            var seen: Set<String> = []
            while day < date(year + 1, 1, 1) {
                let quote = DailyQuote.on(day, in: calendar)
                assert(seen.insert(quote.text).inserted)
                let next = calendar.date(byAdding: .day, value: 1, to: day)!
                assert(DailyQuote.on(next.addingTimeInterval(-1), in: calendar) == quote)
                day = next
            }
            assert(seen.count == (year == 2028 ? 366 : 365))
        }
        assert(DailyQuote.on(date(2028, 2, 29), in: calendar) == entries[59])
        assert(DailyQuote.on(date(2027, 3, 1), in: calendar) == DailyQuote.on(date(2028, 3, 1), in: calendar))
    }

    static func checkHistory() throws {
        var calendar = FocusHistory.localCalendar
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 58))!
        var session = Session(plan: CyclePlan(focus: 1, rest: 1, cycles: 2))
        assert(session.toggle(at: start).isEmpty)
        let tomorrow = start.addingTimeInterval(180)
        let completions = session.advance(to: tomorrow)
        assert(completions == [start.addingTimeInterval(60), tomorrow])
        assert(session.advance(to: tomorrow).isEmpty)
        var history = FocusHistory()
        history.record(completions, in: calendar)
        history.record([tomorrow.addingTimeInterval(3600)], in: calendar)
        assert(history.count(on: start, in: calendar) == 1)
        assert(history.count(on: tomorrow, in: calendar) == 2)
        assert(!history.isLowerBound(on: tomorrow, in: calendar))

        let legacyData = Data(#"{"days":[20261231]}"#.utf8)
        var migrated = try JSONDecoder().decode(FocusHistory.self, from: legacyData)
        assert(migrated.count(on: start, in: calendar) == 1)
        assert(migrated.isLowerBound(on: start, in: calendar))
        migrated.record([start, tomorrow], in: calendar)
        assert(migrated.count(on: start, in: calendar) == 2)
        assert(migrated.count(on: tomorrow, in: calendar) == 1)
        assert(migrated.streak(on: tomorrow, in: calendar) == 2)
        let roundTrip = try JSONDecoder().decode(FocusHistory.self, from: JSONEncoder().encode(migrated))
        assert(roundTrip == migrated)
        assert(history.streak(on: start, in: calendar) == 1)
        assert(history.streak(on: tomorrow, in: calendar) == 2)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: tomorrow)!
        assert(history.streak(on: nextDay, in: calendar) == 2)
        let missedDay = calendar.date(byAdding: .day, value: 1, to: nextDay)!
        assert(history.streak(on: missedDay, in: calendar) == 0)
        history.record([missedDay], in: calendar)
        assert(history.streak(on: missedDay, in: calendar) == 1)
        let saved = try JSONEncoder().encode(SavedTimer(session: session, history: history))
        let restored = try JSONDecoder().decode(SavedTimer.self, from: saved)
        assert(restored.history == history && restored.session.phase == .complete)

        var atBoundary = Session(plan: CyclePlan(focus: 1, rest: 2, cycles: 2))
        atBoundary.toggle(at: start)
        assert(atBoundary.toggle(at: start.addingTimeInterval(60)) == [start.addingTimeInterval(60)])
        assert(atBoundary.phase == .rest && atBoundary.deadline == nil)
    }
}
