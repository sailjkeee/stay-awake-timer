import Combine
import Foundation
import IOKit.pwr_mgt

@MainActor
final class AwakeTimer: ObservableObject {
    enum State: Equatable {
        case ready
        case running(remaining: Int)
        case finished
        case unavailable

        var menuTitle: String {
            guard case .running(let seconds) = self else { return "" }
            return AwakeTimer.timeString(seconds, compact: true)
        }
    }

    static let assertionName = "Stay Awake Timer"

    @Published private(set) var state: State = .ready
    private(set) var totalSeconds = 0

    private let clock = ContinuousClock()
    private var deadline: ContinuousClock.Instant?
    private var assertion: IOPMAssertionID?
    private var ticker: Timer?

    var endTime: Date? {
        guard let deadline else { return nil }
        let remaining = clock.now.duration(to: deadline).components
        let interval = Double(remaining.seconds) + Double(remaining.attoseconds) / 1e18
        return Date(timeIntervalSinceNow: interval)
    }

    var isRunning: Bool {
        if case .running = state { return true }
        return false
    }

    nonisolated static func timeString(_ seconds: Int, compact: Bool = false) -> String {
        let hours = seconds / 3_600
        let rest = String(format: "%02lld:%02lld", Int64(seconds / 60 % 60), Int64(seconds % 60))
        if compact { return hours == 0 ? rest : "\(hours):\(rest)" }
        return String(format: "%02lld", Int64(hours)) + ":" + rest
    }

    static func seconds(hours: String, minutes: String) -> Int? {
        func number(_ entry: String) -> UInt32? {
            let value = entry.trimmingCharacters(in: .whitespacesAndNewlines)
            return value.isEmpty ? 0 : UInt32(value)
        }
        guard let hours = number(hours), let minutes = number(minutes) else { return nil }
        let total = Int(hours) * 3_600 + Int(minutes) * 60
        guard (1...Int(UInt32.max)).contains(total) else { return nil }
        return total
    }

    func start(for seconds: Int) {
        guard assertion == nil, (1...Int(UInt32.max)).contains(seconds) else { return }
        var id = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithDescription(
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            Self.assertionName as CFString,
            nil, nil, nil,
            TimeInterval(seconds),
            kIOPMAssertionTimeoutActionRelease as CFString,
            &id
        )
        guard result == kIOReturnSuccess else {
            state = .unavailable
            return
        }

        assertion = id
        totalSeconds = seconds
        deadline = clock.now.advanced(by: .seconds(seconds))
        state = .running(remaining: seconds)
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.updateCountdown() }
        }
        timer.tolerance = 0.05
        ticker = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func stop() {
        finish(with: .ready)
    }

    private func updateCountdown() {
        guard let deadline else { return }
        let remaining = clock.now.duration(to: deadline)
        guard remaining > .zero else {
            finish(with: .finished)
            return
        }
        let components = remaining.components
        let seconds = Int(components.seconds) + (components.attoseconds > 0 ? 1 : 0)
        let next = State.running(remaining: seconds)
        if state != next { state = next }
    }

    private func finish(with next: State) {
        ticker?.invalidate()
        ticker = nil
        deadline = nil
        totalSeconds = 0
        if let assertion {
            IOPMAssertionRelease(assertion)
            self.assertion = nil
        }
        state = next
    }

    deinit {
        ticker?.invalidate()
        if let assertion { IOPMAssertionRelease(assertion) }
    }
}
