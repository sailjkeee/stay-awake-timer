import SwiftUI

enum TimerLanguage {
    static let isRussian = Locale.preferredLanguages.first?.hasPrefix("ru") == true
    static var title: String { text("Stay Awake Timer", "Таймер бодрствования") }

    static func text(_ english: String, _ russian: String) -> String {
        isRussian ? russian : english
    }
}

struct TimerView: View {
    @ObservedObject var timer: AwakeTimer
    private var hours = SwiftUI.State(initialValue: "0")
    private var minutes = SwiftUI.State(initialValue: "30")

    private var duration: Int? {
        AwakeTimer.seconds(hours: hours.wrappedValue, minutes: minutes.wrappedValue)
    }

    private var displaySeconds: Int {
        if case .running(let remaining) = timer.state { return remaining }
        return duration ?? 0
    }

    var body: some View {
        VStack(spacing: 16) {
            header
            Divider()
            VStack(spacing: 4) {
                Text(status)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(timer.isRunning ? Color.accentColor : .secondary)
                Text(verbatim: AwakeTimer.timeString(displaySeconds))
                    .font(.system(size: 46, weight: .semibold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
            .accessibilityElement(children: .combine)

            if timer.isRunning {
                runningDetails
            } else {
                durationControls
            }

            Button(action: toggleTimer) {
                Label(timer.isRunning ? TimerLanguage.text("Stop", "Остановить") :
                        TimerLanguage.text("Start", "Запустить"),
                      systemImage: timer.isRunning ? "stop.fill" : "play.fill")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 24)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(!timer.isRunning && duration == nil)
        }
        .padding(18)
        .frame(width: 324)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 34, height: 34)
                .accessibilityHidden(true)
            Text(TimerLanguage.title)
                .font(.headline)
            Spacer()
            let quit = TimerLanguage.text("Quit Stay Awake Timer", "Выйти из приложения")
            Button { NSApp.terminate(nil) } label: {
                Image(systemName: "power")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(quit)
            .help(quit + " (⌘Q)")
            .keyboardShortcut("q")
        }
    }

    private var runningDetails: some View {
        VStack(spacing: 12) {
            ProgressView(value: Double(displaySeconds), total: Double(max(1, timer.totalSeconds)))
                .progressViewStyle(.linear)
                .tint(.orange)
                .accessibilityLabel(TimerLanguage.text("Time remaining", "Осталось времени"))
            if let end = timer.endTime {
                let today = Calendar.current.isDateInToday(end)
                let format: Date.FormatStyle = today ? .dateTime.hour().minute() :
                    .dateTime.day().month().hour().minute()
                let prefix = today ? TimerLanguage.text("Ends at ", "Завершение в ") :
                    TimerLanguage.text("Ends ", "Завершение ")
                Text(prefix + end.formatted(format))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var durationControls: some View {
        HStack(spacing: 8) {
            ForEach([15, 30, 60, 120], id: \.self) { value in
                preset(value)
            }
        }
        HStack(spacing: 12) {
            timeField(TimerLanguage.text("Hours", "Часы"), value: hours.projectedValue)
            timeField(TimerLanguage.text("Minutes", "Минуты"), value: minutes.projectedValue)
        }
        .onChange(of: hours.wrappedValue) { _, _ in resetFinishedState() }
        .onChange(of: minutes.wrappedValue) { _, _ in resetFinishedState() }
        if timer.state == .unavailable || duration == nil {
            Text(duration == nil ? TimerLanguage.text(
                "Enter a positive duration using whole numbers.",
                "Введи время больше нуля целыми числами.") : TimerLanguage.text(
                "macOS could not start the timer. Try again.",
                "macOS не удалось запустить таймер. Попробуй ещё раз."))
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func preset(_ value: Int) -> some View {
        let selected = duration == value * 60
        let title = value < 60 ? "\(value)" + TimerLanguage.text(" min", " мин") :
            "\(value / 60)" + TimerLanguage.text(" hr", " ч")
        return Button {
            hours.wrappedValue = String(value / 60)
            minutes.wrappedValue = String(value % 60)
            resetFinishedState()
        } label: {
            Text(title)
                .font(.callout.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 28)
                .foregroundStyle(selected ? Color.accentColor : .primary)
                .background(selected ? Color.accentColor.opacity(0.15) : Color.primary.opacity(0.065),
                            in: RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var status: String {
        switch timer.state {
        case .running:
            return TimerLanguage.text("Keeping Mac awake for", "Mac не уснёт ещё")
        case .finished:
            return TimerLanguage.text("Finished · Next timer", "Время вышло · Новый таймер")
        case .ready, .unavailable:
            return TimerLanguage.text("Keep Mac awake for", "Не давать Mac уснуть")
        }
    }

    private func timeField(_ title: String, value: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(title, text: value)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .monospacedDigit()
                .accessibilityLabel(title)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func toggleTimer() {
        if timer.isRunning {
            timer.stop()
        } else if let duration {
            timer.start(for: duration)
        }
    }

    private func resetFinishedState() {
        if !timer.isRunning && timer.state != .ready { timer.stop() }
    }
}
