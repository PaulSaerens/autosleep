import Foundation
import IOKit.pwr_mgt

/// Keeps the Mac awake with an IOKit power assertion and puts it to sleep on demand.
final class PowerManager {
    private var assertionID: IOPMAssertionID = 0
    private var hasAssertion = false

    /// Prevents idle display sleep (which also prevents idle system sleep).
    func preventSleep(reason: String) {
        guard !hasAssertion else { return }
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason as CFString,
            &assertionID
        )
        hasAssertion = (result == kIOReturnSuccess)
        if !hasAssertion {
            NSLog("AutoSleep: failed to create power assertion (\(result))")
        }
    }

    func allowSleep() {
        guard hasAssertion else { return }
        IOPMAssertionRelease(assertionID)
        hasAssertion = false
        assertionID = 0
    }

    /// Real system sleep (RAM kept powered, screen off). Not a shutdown.
    func sleepSystem() {
        runPmset("sleepnow")
    }

    /// Only turns the display off; the Mac keeps running.
    func sleepDisplay() {
        runPmset("displaysleepnow")
    }

    private func runPmset(_ argument: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = [argument]
        do {
            try process.run()
        } catch {
            NSLog("AutoSleep: pmset \(argument) failed: \(error)")
        }
    }

    deinit {
        allowSleep()
    }
}
