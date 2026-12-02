import AppKit
import SwiftUI

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }

    private var activeFieldEditor: NSTextView? {
        guard let editor = firstResponder as? NSTextView, editor.isFieldEditor else { return nil }
        return editor
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown, let editor = activeFieldEditor,
           !editor.visibleRect.contains(editor.convert(event.locationInWindow, from: nil)) {
            makeFirstResponder(nil)
        }
        super.sendEvent(event)
    }

    override func resignKey() {
        if activeFieldEditor != nil { makeFirstResponder(nil) }
        super.resignKey()
    }

    // The accessory app has no Edit menu to route the field editor’s shortcuts.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           let editor = activeFieldEditor {
            switch event.charactersIgnoringModifiers {
            case "a": editor.selectAll(nil)
            case "c": editor.copy(nil)
            case "v": editor.paste(nil)
            case "x": editor.cut(nil)
            default: return super.performKeyEquivalent(with: event)
            }
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

struct DragArea: NSViewRepresentable {
    final class Handle: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    }
    func makeNSView(context: Context) -> Handle { Handle() }
    func updateNSView(_ nsView: Handle, context: Context) {}
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = TimerModel()
    private let panel = FloatingPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                      backing: .buffered, defer: false)
    private var panelSize: NSSize {
        model.compact ? NSSize(width: 178, height: 55) : NSSize(width: 296, height: 370)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.title = "Pomodoro-overlay"
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: PanelView(model: model))
        host.sizingOptions = []
        panel.contentView = host
        model.compact = UserDefaults.standard.bool(forKey: "compact")
        let visible = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1000, height: 800)
        let defaults = UserDefaults.standard
        var corner = NSPoint(x: visible.maxX - 22, y: visible.maxY - 22)
        if defaults.object(forKey: "right") != nil {
            corner = NSPoint(x: defaults.double(forKey: "right"), y: defaults.double(forKey: "top"))
        }
        place(topRight: corner)
        model.resize = { [weak self] in
            guard let self else { return }
            self.place(topRight: NSPoint(x: self.panel.frame.maxX, y: self.panel.frame.maxY))
            defaults.set(self.model.compact, forKey: "compact")
        }
        panel.orderFrontRegardless()
    }

    private func place(topRight: NSPoint) {
        let size = panelSize
        let screen = NSScreen.screens.first { $0.frame.insetBy(dx: -1, dy: -1).contains(topRight) } ?? panel.screen ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return }
        let x = max(frame.minX, min(frame.maxX - size.width, topRight.x - size.width))
        let y = max(frame.minY, min(frame.maxY - size.height, topRight.y - size.height))
        panel.setFrame(NSRect(origin: NSPoint(x: x, y: y), size: size), display: true)
        panel.invalidateShadow()
    }

    func applicationWillTerminate(_ notification: Notification) {
        UserDefaults.standard.set(panel.frame.maxX, forKey: "right")
        UserDefaults.standard.set(panel.frame.maxY, forKey: "top")
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.setActivationPolicy(.accessory)
application.delegate = delegate
application.run()
