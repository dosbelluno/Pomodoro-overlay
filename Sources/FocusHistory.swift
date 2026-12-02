import Foundation

struct FocusHistory: Codable, Equatable {
    // Version 1.1 stored only the dates. Each of those days represents at least one completion.
    private let days: Set<Int>
    private var counts: [Int: Int]

    init() {
        days = []
        counts = [:]
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        days = try values.decode(Set<Int>.self, forKey: .days)
        counts = try values.decodeIfPresent([Int: Int].self, forKey: .counts) ?? [:]
    }

    static var localCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        calendar.locale = Locale(identifier: "en_US")
        calendar.firstWeekday = 1
        return calendar
    }

    private func key(_ date: Date, in calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return parts.year! * 10000 + parts.month! * 100 + parts.day!
    }

    mutating func record(_ completions: [Date], in calendar: Calendar = localCalendar) {
        for date in completions {
            counts[key(date, in: calendar), default: 0] += 1
        }
    }

    func count(on date: Date, in calendar: Calendar) -> Int {
        let day = key(date, in: calendar)
        return counts[day, default: 0] + (days.contains(day) ? 1 : 0)
    }

    func isLowerBound(on date: Date, in calendar: Calendar) -> Bool {
        days.contains(key(date, in: calendar))
    }

    func contains(_ date: Date, in calendar: Calendar) -> Bool {
        count(on: date, in: calendar) > 0
    }

    func streak(on date: Date, in calendar: Calendar) -> Int {
        var day = calendar.startOfDay(for: date)
        if !contains(day, in: calendar) {
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        var count = 0
        while contains(day, in: calendar) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }
}

struct SavedTimer: Codable {
    let session: Session
    let history: FocusHistory
}
