import AppKit
import Foundation

/// Pauses whatever is playing audio/video before the Mac goes to sleep.
///
/// Two complementary strategies:
/// 1. Send a "pause" (not toggle) command to the system Now Playing session via the
///    private MediaRemote framework. Covers browsers (YouTube, Netflix…), Podcasts, etc.
///    — but only the app that currently owns the Now Playing session.
/// 2. Send an AppleScript `pause` to well-known scriptable players that are running,
///    so they pause even if they're not the current Now Playing app.
@MainActor
enum MediaController {
    static func pauseAll() {
        pauseNowPlaying()
        pauseScriptablePlayers()
    }

    // MARK: - MediaRemote

    private typealias MRMediaRemoteSendCommand = @convention(c) (UInt32, CFDictionary?) -> Bool
    private static let kMRPause: UInt32 = 1

    private static func pauseNowPlaying() {
        let path = "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote"
        guard let handle = dlopen(path, RTLD_NOW),
              let symbol = dlsym(handle, "MRMediaRemoteSendCommand") else {
            NSLog("AutoSleep: MediaRemote unavailable")
            return
        }
        let send = unsafeBitCast(symbol, to: MRMediaRemoteSendCommand.self)
        _ = send(kMRPause, nil)
    }

    // MARK: - AppleScript players

    /// bundle id → AppleScript that pauses it (only sent if the app is already running,
    /// so we never launch a player by accident).
    private static let players: [(bundleID: String, script: String)] = [
        ("com.apple.Music", #"tell application id "com.apple.Music" to pause"#),
        ("com.spotify.client", #"tell application id "com.spotify.client" to pause"#),
        ("com.apple.TV", #"tell application id "com.apple.TV" to pause"#),
        ("com.apple.QuickTimePlayerX", #"tell application id "com.apple.QuickTimePlayerX" to pause every document"#),
        ("org.videolan.vlc", #"tell application id "org.videolan.vlc" to if playing then play"#),
    ]

    private static func pauseScriptablePlayers() {
        let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        for player in players where running.contains(player.bundleID) {
            var error: NSDictionary?
            NSAppleScript(source: player.script)?.executeAndReturnError(&error)
            if let error {
                NSLog("AutoSleep: could not pause \(player.bundleID): \(error)")
            }
        }
    }
}
