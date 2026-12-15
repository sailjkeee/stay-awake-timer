<p align="center"><img src="Resources/AppIcon.png" alt="" width="112" /></p>

# Stay Awake Timer

[Русская версия](README.ru.md) · [Download the DMG](https://github.com/sailjkeee/stay-awake-timer/releases/latest/download/Stay-Awake-Timer-macOS.dmg) · [Release notes](https://github.com/sailjkeee/stay-awake-timer/releases/latest)

Keep your Mac awake for a download, an export, or a long build. Click the stopwatch in the menu bar, set a duration, and press **Start**. The countdown stays visible when you close the panel. When time runs out, your Mac can go back to sleep as usual.

<p align="center">
  <img src="Docs/ready-en.png" width="300" alt="Choose a preset or enter hours and minutes" />
  <img src="Docs/running-en.png" width="300" alt="Countdown, progress, end time, and Stop button" />
</p>

## Using the timer

- Pick 15 minutes, 30 minutes, 1 hour, or 2 hours. You can also type a custom duration, such as 1 hour and 20 minutes.
- Press **Start** or Return. Click outside the panel to close it. The menu bar shows the remaining time down to the second, for example **1:20:00** or **29:59**.
- Click the stopwatch again to see the finish time or press **Stop**. To quit, use the power button at the top of the panel.

Only idle system sleep is paused. The display can turn off, and closing the lid or choosing Sleep still works normally. The app uses a timed [macOS power assertion](https://developer.apple.com/documentation/iokit/kiopmassertiontypepreventuseridlesystemsleep) and leaves your power settings alone. Everything runs locally, without an account, analytics, or network access.

## Install

Requires **macOS 14 or later**. The same DMG contains Apple Silicon and Intel builds. The interface follows your system language and supports English and Russian.

1. Open the [latest DMG](https://github.com/sailjkeee/stay-awake-timer/releases/latest/download/Stay-Awake-Timer-macOS.dmg).
2. Drag **Stay Awake Timer** to **Applications** and open the copy in Applications.
3. Look for the stopwatch in the menu bar. The app has no Dock icon.

The app is signed ad hoc and has not been notarized by Apple. macOS may block the first launch. Review [Apple’s guidance for downloaded apps](https://support.apple.com/en-us/102445) before deciding whether to open it. You can also build from source.

## Build and test

On a Mac with the Xcode Command Line Tools installed, run the following from the project directory.

~~~sh
./check.sh
./build.sh
~~~

The checks exercise duration parsing, the menu bar countdown, early cancellation, and automatic release of the sleep assertion. The app is written to **build/Stay Awake Timer.app**. To run the checks, build both architectures, and create the disk image in one step, run **./package.sh**.

[Report an issue](https://github.com/sailjkeee/stay-awake-timer/issues)

## License

Stay Awake Timer is available under the [Apache License 2.0](LICENSE).
