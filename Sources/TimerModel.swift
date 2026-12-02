import AppKit
import Combine

@MainActor
final class TimerModel: ObservableObject {
    private let key = "timer.v2"
    @Published private(set) var history = FocusHistory()
    @Published private(set) var session: Session
    @Published private(set) var now = Date()
    @Published var compact = false
    @Published var editing = false
    var resize: (() -> Void)?
    private var timer: AnyCancellable?

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(SavedTimer.self, from: data),
           saved.session.plan.isValid {
            session = saved.session
            history = saved.history
        } else if let data = UserDefaults.standard.data(forKey: "session.v1"),
           let restored = try? JSONDecoder().decode(Session.self, from: data),
           restored.plan.isValid {
            session = restored
        } else {
            session = Session()
        }
        refresh()
        timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.refresh() }
    }

    var remaining: Int { Int(ceil(session.remaining(at: now))) }
    var display: String { String(format: "%02d:%02d", remaining / 60, remaining % 60) }
    var running: Bool { session.deadline != nil }
    var label: String {
        switch session.phase {
        case .focus: return "Focus"
        case .rest: return "Break"
        case .complete: return "Complete"
        }
    }
    var action: String {
        if running { return "Pause" }
        if session.phase == .complete { return "Start again" }
        return session.hasStarted ? "Resume" : "Start focus"
    }

    func refresh() {
        let date = Date()
        guard let deadline = session.deadline else {
            if !FocusHistory.localCalendar.isDate(now, inSameDayAs: date) { now = date }
            return
        }
        if date >= deadline {
            history.record(session.advance(to: date))
            save()
        }
        now = date
    }

    func toggle() {
        now = Date()
        history.record(session.toggle(at: now))
        save()
    }

    func reset(_ plan: CyclePlan) {
        guard plan.isValid else { return }
        now = Date()
        history.record(session.advance(to: now))
        session = Session(plan: plan)
        save()
    }

    func changeSize() {
        compact.toggle()
        resize?()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(SavedTimer(session: session, history: history)) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
