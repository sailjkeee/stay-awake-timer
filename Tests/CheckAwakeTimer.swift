import Foundation

@main
struct CheckAwakeTimer {
    @MainActor
    static func main() async throws {
        precondition(AwakeTimer.seconds(hours: " 1 ", minutes: "30") == 5_400)
        precondition(AwakeTimer.seconds(hours: "", minutes: "90") == 5_400)
        precondition(AwakeTimer.seconds(hours: "0", minutes: "0") == nil)
        precondition(AwakeTimer.seconds(hours: "-1", minutes: "30") == nil)
        precondition(AwakeTimer.seconds(hours: "99999999999", minutes: "") == nil)
        precondition(AwakeTimer.seconds(hours: "1200000", minutes: "1") == nil)
        precondition(AwakeTimer.seconds(hours: "", minutes: "1.5") == nil)
        print("Duration input passed")

        precondition(AwakeTimer.State.ready.menuTitle.isEmpty)
        precondition(AwakeTimer.State.finished.menuTitle.isEmpty)
        precondition(AwakeTimer.State.unavailable.menuTitle.isEmpty)
        precondition(AwakeTimer.State.running(remaining: 1).menuTitle == "00:01")
        precondition(AwakeTimer.State.running(remaining: 3599).menuTitle == "59:59")
        precondition(AwakeTimer.State.running(remaining: 3600).menuTitle == "1:00:00")
        precondition(AwakeTimer.State.running(remaining: 90061).menuTitle == "25:01:01")
        precondition(AwakeTimer.timeString(61) == "00:01:01")
        print("Menu and popover time formatting passed")

        let timer = AwakeTimer()
        timer.start(for: 0)
        precondition(timer.state == .ready)
        timer.start(for: 30)
        precondition(timer.state == .running(remaining: 30), "macOS did not start the timer")
        let active = try hasOwnAssertion()
        precondition(active, "The timer did not create an idle sleep assertion")
        timer.start(for: 60)
        precondition(timer.state == .running(remaining: 30))
        precondition(timer.totalSeconds == 30)
        timer.stop()
        let stopped = try hasOwnAssertion()
        precondition(timer.state == .ready && !stopped, "Stop did not release the assertion")
        print("System assertion creation and early release passed")

        timer.start(for: 3)
        precondition(timer.state.menuTitle == "00:03")
        try await Task.sleep(for: .milliseconds(1500))
        precondition(timer.state.menuTitle == "00:02", "The menu title did not count down")
        try await Task.sleep(for: .milliseconds(2500))
        let expired = try hasOwnAssertion()
        precondition(timer.state == .finished && !expired, "The countdown or assertion did not expire")
        precondition(timer.state.menuTitle.isEmpty && timer.totalSeconds == 0)
        timer.start(for: 60)
        precondition(timer.state.menuTitle == "01:00")
        timer.stop()
        precondition(timer.state.menuTitle.isEmpty)
        print("Automatic expiry and release passed")
    }

    private static func hasOwnAssertion() throws -> Bool {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["-g", "assertions"]
        process.standardOutput = output
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        precondition(process.terminationStatus == 0, "pmset could not read assertions")
        let text = String(decoding: data, as: UTF8.self)
        let pid = ProcessInfo.processInfo.processIdentifier
        return text.split(separator: "\n").contains {
            $0.contains("pid \(pid)(") && $0.contains("PreventUserIdleSystemSleep") &&
            $0.contains("Stay Awake Timer")
        }
    }
}
