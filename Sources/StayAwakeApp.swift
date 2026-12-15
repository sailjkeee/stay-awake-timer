import AppKit
import Combine
import SwiftUI

@main
@MainActor
final class StayAwakeApp: NSObject, NSApplicationDelegate {
    private let timer = AwakeTimer()
    private let popover = NSPopover()
    private var item: NSStatusItem?
    private var observation: AnyCancellable?

    static func main() {
        let app = NSApplication.shared
        let delegate = StayAwakeApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.item = item
        item.autosaveName = "StayAwakeTimer"
        guard let button = item.button else { return }
        button.image = Self.menuIcon()
        button.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        button.target = self
        button.action = #selector(togglePopover)
        observation = timer.$state.sink { [weak button] state in
            let time = state.menuTitle
            let label = time.isEmpty ? TimerLanguage.title :
                TimerLanguage.title + " · " + TimerLanguage.text("Remaining ", "Осталось ") + time
            button?.title = time
            button?.imagePosition = time.isEmpty ? .imageOnly : .imageLeading
            button?.toolTip = label
            button?.setAccessibilityLabel(label)
        }

        // Keep the controller alive while the popover is closed, including custom input.
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: TimerView(timer: timer))
        // Show where the timer lives on launch, once AppKit has positioned its status item.
        DispatchQueue.main.async { [weak self] in self?.showPopover() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !popover.isShown { showPopover() }
        return true
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard !popover.isShown, let button = item?.button else { return }
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer.stop()
    }

    // A template image follows the menu bar tint, even on a light wallpaper in dark mode.
    static func menuIcon() -> NSImage {
        let icon = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let face = NSBezierPath(ovalIn: NSRect(x: 2.25, y: 1, width: 13.5, height: 13.5))
            face.lineWidth = 1.55
            face.stroke()
            NSBezierPath(roundedRect: NSRect(x: 6.5, y: 16, width: 5, height: 1.8),
                         xRadius: 0.9, yRadius: 0.9).fill()
            let hands = NSBezierPath()
            hands.move(to: NSPoint(x: 5.8, y: 10.1))
            hands.line(to: NSPoint(x: 9, y: 8))
            hands.line(to: NSPoint(x: 12.5, y: 10.4))
            hands.lineWidth = 1.55
            hands.lineJoinStyle = .round
            hands.lineCapStyle = .round
            hands.stroke()
            let sun = NSBezierPath()
            sun.appendArc(withCenter: NSPoint(x: 9, y: 4.2), radius: 2.4,
                          startAngle: 0, endAngle: 180)
            sun.close()
            sun.fill()
            return true
        }
        icon.isTemplate = true
        return icon
    }
}
