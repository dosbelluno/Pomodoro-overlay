import AppKit
import Combine

@MainActor
final class TimerModel: ObservableObject {
    private let key = "timer.v2"
    private let defaults: UserDefaults
    private let playChime: @MainActor () -> Void
    @Published private(set) var history = FocusHistory()
    @Published private(set) var session: Session
    @Published private(set) var now = Date()
    @Published private(set) var soundSettings: SoundSettings
    private let ambientPlayer = AmbientPlayer()

    var activeSound: FocusSound {
        running && session.phase == .focus ? soundSettings.sound : .off
    }

    private func updateAmbientSound() {
        ambientPlayer.update(sound: activeSound, volume: soundSettings.volume)
    }

    func setSoundSettings(_ settings: SoundSettings) {
        guard settings != soundSettings, (0...1).contains(settings.volume) else { return }
        soundSettings = settings
        defaults.set(try? JSONEncoder().encode(settings), forKey: "focusSound.v1")
        updateAmbientSound()
    }
    @Published var compact = false
    @Published var editing = false
    var resize: (() -> Void)?
    private var timer: AnyCancellable?

    init(defaults: UserDefaults = .standard, playChime: @escaping @MainActor () -> Void = TimerModel.soundPhaseEnd) {
        self.defaults = defaults
        self.playChime = playChime
        if let data = defaults.data(forKey: "focusSound.v1"),
           let saved = try? JSONDecoder().decode(SoundSettings.self, from: data),
           (0...1).contains(saved.volume) {
            soundSettings = saved
        } else {
            soundSettings = SoundSettings()
        }
        if let data = defaults.data(forKey: key),
           let saved = try? JSONDecoder().decode(SavedTimer.self, from: data),
           saved.session.plan.isValid {
            session = saved.session
            history = saved.history
        } else if let data = defaults.data(forKey: "session.v1"),
           let restored = try? JSONDecoder().decode(Session.self, from: data),
           restored.plan.isValid {
            session = restored
        } else {
            session = Session()
        }
        refresh(at: Date(), announce: false)
        updateAmbientSound()
        timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.refresh(at: Date()) }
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

    private static let chime = Bundle.main.url(forResource: "Chime", withExtension: "wav")
        .flatMap { NSSound(contentsOf: $0, byReference: false) }

    private static func soundPhaseEnd() {
        if chime?.play() != true { NSSound.beep() }
    }

    private func advanceIfDue(at date: Date, announce: Bool = true) {
        guard let deadline = session.deadline, date >= deadline else { return }
        history.record(session.advance(to: date))
        if announce { playChime() }
    }

    func refresh(at date: Date, announce: Bool = true) {
        guard let deadline = session.deadline else {
            if !FocusHistory.localCalendar.isDate(now, inSameDayAs: date) { now = date }
            return
        }
        if date >= deadline {
            advanceIfDue(at: date, announce: announce)
            save()
        }
        now = date
    }

    func toggle() {
        now = Date()
        advanceIfDue(at: now)
        session.toggle(at: now)
        save()
    }

    func skipBreak() {
        guard session.phase == .rest else { return }
        now = Date()
        let cycle = session.cycle
        advanceIfDue(at: now)
        if session.cycle == cycle { session.skipBreak(at: now) }
        save()
    }

    func reset(_ plan: CyclePlan) {
        guard plan.isValid else { return }
        now = Date()
        advanceIfDue(at: now)
        session = Session(plan: plan)
        save()
    }

    func changeSize() {
        compact.toggle()
        resize?()
    }

    private func save() {
        updateAmbientSound()
        if let data = try? JSONEncoder().encode(SavedTimer(session: session, history: history)) {
            defaults.set(data, forKey: key)
        }
    }
}
