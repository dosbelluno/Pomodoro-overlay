import AppKit
import SwiftUI

let paper = Color(red: 0.97, green: 0.96, blue: 0.925)
private let ink = Color(red: 0.16, green: 0.16, blue: 0.14)
let muted = Color(red: 0.38, green: 0.37, blue: 0.33)
let orange = Color(red: 0.81, green: 0.275, blue: 0.135)
private let green = Color(red: 0.22, green: 0.43, blue: 0.34)
let rule = ink.opacity(0.15)

struct IconButton: View {
    let icon: String
    let label: String
    let perform: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: perform) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold))
                .frame(width: 27, height: 27)
                .background(hover ? rule : Color.clear, in: RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(label).accessibilityLabel(label)
        .onHover { hover = $0 }
    }
}

private struct Dial: View {
    let fraction: Double
    let accent: Color

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = min(center.x, center.y) - 4
            let circle = CGRect(x: center.x-r, y: center.y-r, width: r*2, height: r*2)
            context.stroke(Path(ellipseIn: circle), with: .color(rule), lineWidth: 4)
            if fraction > 0 {
                var arc = Path()
                arc.addArc(center: center, radius: r, startAngle: .degrees(-90),
                           endAngle: .degrees(-90 + 360 * fraction), clockwise: false)
                context.stroke(arc, with: .color(accent), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
            for index in 0..<60 {
                let angle = Double(index) * .pi / 30 - .pi / 2
                let major = index.isMultiple(of: 5)
                func point(_ radius: CGFloat) -> CGPoint {
                    CGPoint(x: center.x + CGFloat(Darwin.cos(angle)) * radius, y: center.y + CGFloat(Darwin.sin(angle)) * radius)
                }
                var tick = Path()
                tick.move(to: point(r - 8))
                tick.addLine(to: point(r - (major ? 16 : 11)))
                context.stroke(tick, with: .color(ink.opacity(major ? 0.65 : 0.23)), lineWidth: major ? 1.5 : 1)
            }
        }.accessibilityHidden(true)
    }
}

private struct PrimaryButton: View {
    let label: String
    let icon: String
    let perform: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 9) {
                Image(systemName: icon).font(.system(size: 11, weight: .bold))
                Text(label).font(.system(size: 14, weight: .semibold))
            }
            .frame(maxWidth: .infinity).frame(height: 41)
            .foregroundStyle(paper).background(hover ? muted : ink, in: Capsule())
        }.buttonStyle(.plain).onHover { hover = $0 }
    }
}

struct PanelView: View {
    @ObservedObject var model: TimerModel
    @State private var draft = CyclePlanDraft(CyclePlan())
    @State private var draftSound = SoundSettings()
    @State private var showingHistory = false

    private var accent: Color { model.session.phase == .focus ? orange : green }
    private var fraction: Double {
        model.session.phase == .complete ? 1 : min(1, Double(model.remaining) / model.session.duration)
    }

    var body: some View {
        Group {
            if model.compact { mini }
            else {
                VStack(spacing: 0) {
                    header
                    Rectangle().fill(rule).frame(height: 1)
                    if showingHistory {
                        HistoryView(history: model.history, today: FocusHistory.localCalendar.startOfDay(for: model.now))
                    } else if model.editing { editor } else { dashboard }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(ink)
        .background(paper)
        .clipShape(RoundedRectangle(cornerRadius: model.compact ? 18 : 21, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: model.compact ? 18 : 21, style: .continuous)
                .strokeBorder(ink.opacity(0.19), lineWidth: 1).allowsHitTesting(false)
        }
        .preferredColorScheme(.light)
    }

    private var header: some View {
        HStack(spacing: 2) {
            HStack(spacing: 5) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 22, height: 22)
                Text("Pomodoro-overlay").font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.82)
                Spacer()
            }.overlay { DragArea().accessibilityHidden(true) }
            if showingHistory {
                IconButton(icon: "arrow.uturn.backward", label: "Back to timer") { showingHistory = false }
                    .keyboardShortcut(.cancelAction)
            } else if !model.editing {
                IconButton(icon: "calendar", label: "Monthly streak") { showingHistory = true }
                IconButton(icon: "slider.horizontal.3", label: "Cycle settings") {
                    draft = CyclePlanDraft(model.session.plan)
                    draftSound = model.soundSettings
                    model.editing = true
                }
                IconButton(icon: "rectangle.compress.vertical", label: "Compact view", perform: model.changeSize)
            }
            IconButton(icon: "xmark", label: "Quit Pomodoro-overlay") { NSApp.terminate(nil) }
        }.padding(.horizontal, 12).frame(height: 47)
    }

    private var dashboard: some View {
        VStack(spacing: 0) {
            Spacer()
            ZStack {
                Dial(fraction: fraction, accent: accent)
                VStack(spacing: 4) {
                    Text(model.label.uppercased()).tracking(2)
                        .font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(accent)
                    Text(model.display).monospacedDigit().font(.system(size: 47, weight: .medium, design: .rounded))
                        .tracking(-2)
                    Text(model.session.plan.limitsCycles ? "Cycle \(model.session.cycle) of \(model.session.plan.cycles)" : "Cycle \(model.session.cycle) · ∞")
                        .font(.system(size: 12, weight: .medium)).foregroundStyle(muted)
                }
            }.frame(width: 207, height: 207)
            Spacer()
            HStack(spacing: 9) {
                PrimaryButton(label: model.action, icon: model.running ? "pause.fill" : "play.fill", perform: model.toggle)
                    .keyboardShortcut(.space, modifiers: [])
                IconButton(icon: "arrow.counterclockwise", label: "Reset session") { model.reset(model.session.plan) }
                    .frame(width: 41, height: 41).overlay { Circle().strokeBorder(rule).allowsHitTesting(false) }
            }
            if model.session.phase == .rest {
                Button(action: model.skipBreak) {
                    Label("Skip break", systemImage: "forward.end.fill")
                }.buttonStyle(.plain).font(.system(size: 12, weight: .semibold)).padding(.top, 10)
            } else {
                Text("\(model.session.plan.focus) min focus   ·   \(model.session.plan.rest) min break")
                    .font(.system(size: 11, weight: .medium)).foregroundStyle(muted).padding(.top, 12)
            }
        }.padding(.horizontal, 18).padding(.bottom, 15)
    }

    private var mini: some View {
        HStack(spacing: model.session.phase == .rest ? 2 : 7) {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(model.label.uppercased())  \(model.session.cycle)/\(model.session.plan.limitsCycles ? String(model.session.plan.cycles) : "∞")")
                    .font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(accent)
                Text(model.display).monospacedDigit().font(.system(size: 23, weight: .semibold, design: .rounded))
            }
            .overlay { DragArea().accessibilityHidden(true) }
            Spacer(minLength: 2)
            IconButton(icon: model.running ? "pause.fill" : "play.fill", label: model.action, perform: model.toggle)
                .keyboardShortcut(.space, modifiers: [])
            if model.session.phase == .rest {
                IconButton(icon: "forward.end.fill", label: "Skip break", perform: model.skipBreak)
            }
            IconButton(icon: "arrow.up.left.and.arrow.down.right", label: "Expand timer", perform: model.changeSize)
        }.padding(.horizontal, model.session.phase == .rest ? 8 : 13)
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Cycle settings").font(.system(size: 23, weight: .bold, design: .rounded))
                .padding(.top, 11).padding(.bottom, 4)
            valueRow("Focus", unit: "min", value: $draft.focus, range: 1...180)
            valueRow("Break", unit: "min", value: $draft.rest, range: 1...60)
            valueRow("Cycle limit", unit: "", value: $draft.cycles, range: 1...24, enabled: $draft.limitsCycles)
            HStack {
                Text("Focus sound").font(.system(size: 14, weight: .semibold))
                Spacer()
                Picker("Focus sound", selection: $draftSound.sound) {
                    ForEach(FocusSound.allCases, id: \.self) { sound in Text(sound.rawValue).tag(sound) }
                }.labelsHidden().frame(width: 123)
            }.frame(height: 34)
            if draftSound.sound != .off {
                HStack {
                    Image(systemName: "speaker.fill")
                    Slider(value: $draftSound.volume, in: 0...1).accessibilityLabel("Focus sound volume")
                    Image(systemName: "speaker.wave.3.fill")
                }.font(.caption).foregroundStyle(muted).frame(height: 22)
            }
            Group {
                if draft.plan == nil {
                    Text("Enter whole numbers: focus 1–180, break 1–60, cycles 1–24.")
                } else if draftSound.sound == .binaural {
                    Text("Use stereo headphones for the 40 Hz beat.")
                } else if !draft.limitsCycles {
                    Text("Focus and breaks repeat until you stop.")
                } else {
                    Text("A break follows each focus period except the last.")
                }
            }
                .font(.system(size: 11)).foregroundStyle(muted).padding(.top, 4)
            Spacer()
            PrimaryButton(label: model.session.hasStarted && draft.plan != model.session.plan ? "Save & reset session" : "Save settings", icon: "checkmark", perform: saveSettings)
                .disabled(draft.plan == nil).opacity(draft.plan == nil ? 0.5 : 1)
            Button("Cancel") { model.editing = false }.buttonStyle(.plain)
                .font(.system(size: 12)).frame(maxWidth: .infinity).padding(.top, 9)
                .keyboardShortcut(.cancelAction)
        }.padding(.horizontal, 18).padding(.bottom, 10)
            .onSubmit(saveSettings)
    }

    private func saveSettings() {
        guard let plan = draft.plan else { return }
        if plan != model.session.plan { model.reset(plan) }
        model.setSoundSettings(draftSound)
        model.editing = false
    }

    private func valueRow(_ title: String, unit: String, value: Binding<String>, range: ClosedRange<Int>, enabled: Binding<Bool>? = nil) -> some View {
        let number = Int(value.wrappedValue)
        let valid = number.map(range.contains) ?? false
        return HStack(spacing: 6) {
            if let enabled {
                Toggle(title, isOn: enabled).toggleStyle(.switch).controlSize(.mini)
                    .font(.system(size: 14, weight: .semibold)).fixedSize()
            } else {
                Text(title).font(.system(size: 14, weight: .semibold))
            }
            Spacer()
            if enabled?.wrappedValue == false {
                Text("Unlimited").font(.system(size: 13, weight: .medium)).foregroundStyle(muted)
            } else {
                IconButton(icon: "minus", label: "Decrease \(title)") {
                    if let number, valid { value.wrappedValue = String(number - 1) }
                }.disabled(!valid || number == range.lowerBound)
                TextField(title, text: value)
                    .textFieldStyle(.roundedBorder).multilineTextAlignment(.center)
                    .font(.system(size: 13, weight: .medium)).monospacedDigit().frame(width: 46)
                    .accessibilityLabel(unit.isEmpty ? title : "\(title) minutes")
                Text(unit).font(.caption).foregroundStyle(muted).frame(width: 21)
                IconButton(icon: "plus", label: "Increase \(title)") {
                    if let number, valid { value.wrappedValue = String(number + 1) }
                }.disabled(!valid || number == range.upperBound)
            }
        }.frame(height: 34).overlay(alignment: .bottom) { Rectangle().fill(rule).frame(height: 1) }
    }
}
