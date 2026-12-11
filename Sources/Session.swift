import Foundation

struct CyclePlan: Codable, Equatable {
    var focus = 25
    var rest = 5
    var cycles = 4
    var limitsCycles = true

    var isValid: Bool {
        (1...180).contains(focus) && (1...60).contains(rest) && (1...24).contains(cycles)
    }
}

extension CyclePlan {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        focus = try values.decode(Int.self, forKey: .focus)
        rest = try values.decode(Int.self, forKey: .rest)
        cycles = try values.decode(Int.self, forKey: .cycles)
        limitsCycles = try values.decodeIfPresent(Bool.self, forKey: .limitsCycles) ?? true
    }
}

struct CyclePlanDraft {
    var focus: String
    var rest: String
    var cycles: String
    var limitsCycles: Bool
    private let savedCycles: Int

    init(_ plan: CyclePlan) {
        focus = String(plan.focus)
        rest = String(plan.rest)
        cycles = String(plan.cycles)
        savedCycles = plan.cycles
        limitsCycles = plan.limitsCycles
    }

    var plan: CyclePlan? {
        guard let focus = Int(focus), let rest = Int(rest) else { return nil }
        var count = savedCycles
        if let entered = Int(cycles), (1...24).contains(entered) {
            count = entered
        } else if limitsCycles {
            return nil
        }
        let result = CyclePlan(focus: focus, rest: rest, cycles: count, limitsCycles: limitsCycles)
        return result.isValid ? result : nil
    }
}

enum Phase: String, Codable { case focus, rest, complete }

struct Session: Codable {
    private(set) var plan: CyclePlan
    private(set) var phase = Phase.focus
    private(set) var cycle = 1
    private(set) var secondsLeft: TimeInterval
    private(set) var deadline: Date?
    private(set) var hasStarted = false

    init(plan: CyclePlan = CyclePlan()) {
        self.plan = plan
        secondsLeft = TimeInterval(plan.focus * 60)
    }

    var duration: TimeInterval { TimeInterval((phase == .rest ? plan.rest : plan.focus) * 60) }

    func remaining(at now: Date) -> TimeInterval {
        max(0, deadline?.timeIntervalSince(now) ?? secondsLeft)
    }

    @discardableResult
    mutating func toggle(at now: Date) -> [Date] {
        let completions = advance(to: now)
        if phase == .complete { self = Session(plan: plan) }
        if deadline != nil {
            secondsLeft = remaining(at: now)
            deadline = nil
        } else {
            deadline = now.addingTimeInterval(secondsLeft)
            hasStarted = true
        }
        return completions
    }

    mutating func skipBreak(at now: Date) {
        guard phase == .rest, deadline.map({ $0 > now }) ?? true else { return }
        startNextFocus(at: now)
    }

    private mutating func startNextFocus(at start: Date) {
        cycle += 1
        phase = .focus
        secondsLeft = duration
        deadline = start.addingTimeInterval(secondsLeft)
    }

    @discardableResult
    mutating func advance(to now: Date) -> [Date] {
        var completions: [Date] = []
        while let end = deadline, end <= now {
            if phase == .focus { completions.append(end) }
            switch phase {
            case .focus where plan.limitsCycles && cycle >= plan.cycles:
                phase = .complete
                secondsLeft = 0
                deadline = nil
                return completions
            case .focus: phase = .rest
            case .rest:
                startNextFocus(at: end)
                continue
            case .complete: return completions
            }
            secondsLeft = duration
            deadline = end.addingTimeInterval(secondsLeft)
        }
        return completions
    }
}
