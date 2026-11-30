import ServiceManagement
import SwiftUI

@main
struct AutoSleepApp: App {
    @StateObject private var timer = SleepTimer()

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(timer)
        } label: {
            MenuBarLabel(timer: timer)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarLabel: View {
    @ObservedObject var timer: SleepTimer

    var body: some View {
        if timer.isActive {
            HStack(spacing: 4) {
                Image(systemName: "cup.and.saucer.fill")
                Text(timer.shortRemaining).monospacedDigit()
            }
        } else {
            Image(systemName: "moon.zzz")
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var timer: SleepTimer

    @AppStorage(SettingsKey.endAction) private var endAction: EndAction = .sleepSystem
    @AppStorage(SettingsKey.pauseMedia) private var pauseMedia = true
    @AppStorage(SettingsKey.customMinutes) private var customMinutes = 90
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    /// Slider positions: fine-grained for short durations, coarser for long ones.
    private static let steps = [5, 10, 15, 20, 30, 45, 60, 75, 90, 105, 120, 150, 180,
                                210, 240, 300, 360, 420, 480, 600, 720]
    private static let quickPicks = [15, 30, 60, 120, 240]

    private var sliderIndex: Binding<Double> {
        Binding(
            get: { Double(Self.steps.firstIndex { $0 >= customMinutes } ?? Self.steps.count - 1) },
            set: { customMinutes = Self.steps[Int($0.rounded())] }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            status

            Divider()

            durationPicker

            Button {
                timer.start(minutes: customMinutes)
            } label: {
                Group {
                    if timer.isActive {
                        Text("Restart for \(formatDuration(customMinutes))")
                    } else {
                        Text("Keep awake for \(formatDuration(customMinutes))")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Divider()

            Text("When time is up").font(.subheadline).foregroundStyle(.secondary)

            Picker("", selection: $endAction) {
                ForEach(EndAction.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Toggle("Pause music & videos", isOn: $pauseMedia)

            Divider()

            Toggle("Launch at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { enabled in
                    do {
                        if enabled { try SMAppService.mainApp.register() }
                        else { try SMAppService.mainApp.unregister() }
                    } catch {
                        NSLog("AutoSleep: launch at login failed: \(error)")
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }

            HStack {
                Button("Sleep now") { timer.sleepNow() }
                Spacer()
                Button("Quit") {
                    timer.cancel()
                    NSApplication.shared.terminate(nil)
                }
            }
        }
        .padding(16)
        .frame(width: 300)
    }

    private var durationPicker: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(formatDuration(customMinutes))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Spacer()
                TimelineView(.everyMinute) { context in
                    let end = context.date.addingTimeInterval(TimeInterval(customMinutes * 60))
                    Text("until \(end.formatted(date: .omitted, time: .shortened))")
                        .foregroundStyle(.secondary)
                }
            }

            Slider(value: sliderIndex, in: 0...Double(Self.steps.count - 1)) {
                EmptyView()
            } minimumValueLabel: {
                Text("5m").font(.caption).foregroundStyle(.secondary)
            } maximumValueLabel: {
                Text("12h").font(.caption).foregroundStyle(.secondary)
            }
            .labelsHidden()

            HStack(spacing: 6) {
                ForEach(Self.quickPicks, id: \.self) { minutes in
                    Button(formatDuration(minutes)) {
                        withAnimation(.snappy) { customMinutes = minutes }
                    }
                    .buttonStyle(ChipStyle(selected: customMinutes == minutes))
                }
            }
        }
    }

    @ViewBuilder
    private var status: some View {
        if let end = timer.endDate {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "cup.and.saucer.fill").foregroundStyle(.orange)
                    Text("Awake until \(end.formatted(date: .omitted, time: .shortened))")
                        .font(.headline)
                    Spacer()
                    Text(timer.longRemaining)
                        .font(.system(.title3, design: .rounded).monospacedDigit())
                }
                HStack {
                    Button("+15 min") { timer.extend(minutes: 15) }
                    Button("+1 h") { timer.extend(minutes: 60) }
                    Spacer()
                    Button("Cancel", role: .cancel) { timer.cancel() }
                }
                .controlSize(.small)
            }
        } else {
            HStack {
                Image(systemName: "moon.zzz").foregroundStyle(.secondary)
                Text("Normal sleep settings").font(.headline)
            }
        }
    }
}

/// "45 min", "1 h", "1 h 30"
func formatDuration(_ minutes: Int) -> String {
    let h = minutes / 60, m = minutes % 60
    switch (h, m) {
    case (0, _): return "\(m) min"
    case (_, 0): return "\(h) h"
    default: return "\(h) h \(String(format: "%02d", m))"
    }
}

/// Small capsule button used for the quick-pick durations.
struct ChipStyle: ButtonStyle {
    var selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(selected ? .semibold : .regular))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background(
                Capsule().fill(selected ? Color.accentColor : Color.primary.opacity(configuration.isPressed ? 0.18 : 0.08))
            )
            .contentShape(Capsule())
    }
}
