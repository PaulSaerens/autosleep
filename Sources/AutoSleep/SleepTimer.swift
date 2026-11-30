import AppKit
import Foundation

enum EndAction: String, CaseIterable, Identifiable {
    case sleepSystem
    case displayOff

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sleepSystem: return String(localized: "Sleep Mac")
        case .displayOff: return String(localized: "Screen off")
        }
    }
}

enum SettingsKey {
    static let endAction = "endAction"
    static let pauseMedia = "pauseMedia"
    static let customMinutes = "customMinutes"
}

/// Countdown that keeps the Mac awake until `endDate`, then pauses media and sleeps.
@MainActor
final class SleepTimer: ObservableObject {
    @Published private(set) var endDate: Date?
    @Published private(set) var remaining: TimeInterval = 0

    var isActive: Bool { endDate != nil }

    private let power = PowerManager()
    private var ticker: Timer?
    private var wakeObserver: NSObjectProtocol?

    init() {
        UserDefaults.standard.register(defaults: [
            SettingsKey.endAction: EndAction.sleepSystem.rawValue,
            SettingsKey.pauseMedia: true,
            SettingsKey.customMinutes: 90,
        ])

        // If the Mac was put to sleep manually (lid closed…) and woken after the deadline,
        // don't immediately send it back to sleep: just stop the timer.
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let end = self.endDate else { return }
                if Date() >= end { self.cancel() }
            }
        }
    }

    // MARK: - Controls

    func start(minutes: Int) {
        guard minutes > 0 else { return }
        endDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        power.preventSleep(reason: "AutoSleep: staying awake for \(minutes) min")
        startTicker()
        tick()
    }

    func extend(minutes: Int) {
        guard let end = endDate else { return start(minutes: minutes) }
        endDate = end.addingTimeInterval(TimeInterval(minutes * 60))
        tick()
    }

    func cancel() {
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        remaining = 0
        power.allowSleep()
    }

    /// Runs the end-of-timer sequence right now.
    func sleepNow() {
        cancel()
        let defaults = UserDefaults.standard
        let action = EndAction(rawValue: defaults.string(forKey: SettingsKey.endAction) ?? "") ?? .sleepSystem
        let pauseMedia = defaults.bool(forKey: SettingsKey.pauseMedia)

        if pauseMedia {
            MediaController.pauseAll()
        }
        // Give players a moment to actually pause before the Mac goes down.
        DispatchQueue.main.asyncAfter(deadline: .now() + (pauseMedia ? 1.5 : 0)) { [power] in
            switch action {
            case .sleepSystem: power.sleepSystem()
            case .displayOff: power.sleepDisplay()
            }
        }
    }

    // MARK: - Ticking

    private func startTicker() {
        ticker?.invalidate()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func tick() {
        guard let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining <= 0 {
            sleepNow()
        }
    }

    // MARK: - Formatting

    /// Compact label for the menu bar: "12:04" under an hour, "1h23" above.
    var shortRemaining: String {
        let total = Int(remaining.rounded(.up))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%dh%02d", h, m) : String(format: "%d:%02d", m, s)
    }

    var longRemaining: String {
        let total = Int(remaining.rounded(.up))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}
