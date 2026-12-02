import Foundation

struct CyclePlan: Codable, Equatable {
    var focus = 25
    var rest = 5
    var cycles = 4

    var isValid: Bool {
        (1...180).contains(focus) && (1...60).contains(rest) && (1...24).contains(cycles)
    }
}

struct CyclePlanDraft {
    var focus: String
    var rest: String
    var cycles: String

    init(_ plan: CyclePlan) {
        focus = String(plan.focus)
        rest = String(plan.rest)
        cycles = String(plan.cycles)
    }

    var plan: CyclePlan? {
        guard let focus = Int(focus), let rest = Int(rest), let cycles = Int(cycles) else { return nil }
        let result = CyclePlan(focus: focus, rest: rest, cycles: cycles)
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

    @discardableResult
    mutating func advance(to now: Date) -> [Date] {
        var completions: [Date] = []
        while let end = deadline, end <= now {
            if phase == .focus { completions.append(end) }
            switch phase {
            case .focus where cycle == plan.cycles:
                phase = .complete
                secondsLeft = 0
                deadline = nil
                return completions
            case .focus: phase = .rest
            case .rest:
                cycle += 1
                phase = .focus
            case .complete: return completions
            }
            secondsLeft = duration
            deadline = end.addingTimeInterval(secondsLeft)
        }
        return completions
    }
}
