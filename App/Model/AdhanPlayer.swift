import AVFoundation
import Observation

/// The full adhan, from the recording in the app. Never streamed.
@MainActor @Observable
final class AdhanPlayer: NSObject, AVAudioPlayerDelegate {
    private(set) var isPlaying = false
    private(set) var position: TimeInterval = 0
    private(set) var duration: TimeInterval = 0
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored var onFinish: (() -> Void)?

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(interrupted(_:)), name: AVAudioSession.interruptionNotification, object: nil)
    }

    /// A separate Fajr recording (with "as-salatu khayrun min an-nawm") is used when the app has one.
    static func recording(fajr: Bool) -> URL? {
        if fajr, let url = Bundle.main.url(forResource: "adhan-fajr", withExtension: "mp3") { return url }
        return Bundle.main.url(forResource: "adhan", withExtension: "mp3")
    }

    static var hasFajrRecording: Bool { Bundle.main.url(forResource: "adhan-fajr", withExtension: "mp3") != nil }

    func play(fajr: Bool, volume: Double, evenOnSilent: Bool) {
        stop()
        guard let url = Self.recording(fajr: fajr), let player = try? AVAudioPlayer(contentsOf: url) else { return }
        let session = AVAudioSession.sharedInstance()
        // "Solo ambient" obeys the silent switch; "playback" is only used if the user asked for it.
        try? session.setCategory(evenOnSilent ? .playback : .soloAmbient)
        try? session.setActive(true)
        player.delegate = self
        player.volume = Float(volume)
        guard player.play() else { return }
        self.player = player
        duration = player.duration
        position = 0
        isPlaying = true
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                guard let self, let player = self.player else { return }
                self.position = player.currentTime
            }
        }
    }

    func stop() {
        guard player != nil else { return }
        ticker?.cancel()
        player?.stop()
        player = nil
        isPlaying = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.stop()
            self.onFinish?()
        }
    }

    @objc nonisolated private func interrupted(_ note: Notification) {
        // A call or another alarm takes over: the adhan ends rather than resuming later.
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              AVAudioSession.InterruptionType(rawValue: raw) == .began else { return }
        Task { @MainActor in
            self.stop()
            self.onFinish?()
        }
    }
}
