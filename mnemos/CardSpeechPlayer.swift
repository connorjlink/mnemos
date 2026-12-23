import AVFoundation
import Foundation
import MediaPlayer

@MainActor
final class CardSpeechPlayer: NSObject, @preconcurrency AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var currentUtterance: AVSpeechUtterance?
    private var isPaused = false
    private var hasTrack = false
    private var onPrevious: (@MainActor () -> Void)?
    private var onNext: (@MainActor () -> Void)?
    private var onReplay: (@MainActor () -> Void)?
    private var commandTargets: [(MPRemoteCommand, Any)] = []

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func installRemoteCommands(
        onPrevious: @escaping @MainActor () -> Void,
        onNext: @escaping @MainActor () -> Void,
        onReplay: @escaping @MainActor () -> Void
    ) {
        self.onPrevious = onPrevious
        self.onNext = onNext
        self.onReplay = onReplay
        guard commandTargets.isEmpty else { return }

        let commands = MPRemoteCommandCenter.shared()
        addTarget(for: commands.previousTrackCommand) { [weak self] in
            self?.onPrevious?()
        }
        addTarget(for: commands.nextTrackCommand) { [weak self] in
            self?.onNext?()
        }
        addTarget(for: commands.pauseCommand) { [weak self] in
            self?.pause()
        }
        addTarget(for: commands.playCommand) { [weak self] in
            self?.playOrReplay()
        }
        addTarget(for: commands.togglePlayPauseCommand) { [weak self] in
            self?.togglePlayPause()
        }
    }

    func speak(
        text: String,
        languageIdentifier: String,
        title: String,
        artist: String
    ) async throws {
        finishSession()
        guard !text.isEmpty else { return }
        guard !languageIdentifier.isEmpty,
              let voice = AVSpeechSynthesisVoice(language: languageIdentifier) else {
            throw SpeechPlaybackError.voiceUnavailable
        }

        #if os(iOS)
        try await activateAudioSession()
        try Task.checkCancellation()
        #endif

        isPaused = false
        hasTrack = true

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        currentUtterance = utterance

        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: text,
            MPMediaItemPropertyArtist: artist,
            MPMediaItemPropertyAlbumTitle: title,
            MPNowPlayingInfoPropertyPlaybackRate: 1.0,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0
        ]
        MPNowPlayingInfoCenter.default().playbackState = .playing
        updatePlaybackCommands()
        synthesizer.speak(utterance)
    }

    #if os(iOS)
    private func activateAudioSession() async throws {
        try await Task.detached(priority: .userInitiated) {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .spokenAudio)
            try audioSession.setActive(true)
        }
        .value
    }
    #endif

    func updateNavigationAvailability(canGoPrevious: Bool, canGoNext: Bool) {
        let commands = MPRemoteCommandCenter.shared()
        commands.previousTrackCommand.isEnabled = hasTrack && canGoPrevious
        commands.nextTrackCommand.isEnabled = hasTrack && canGoNext
    }

    func finishSession() {
        synthesizer.stopSpeaking(at: .immediate)
        currentUtterance = nil
        isPaused = false
        hasTrack = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        MPNowPlayingInfoCenter.default().playbackState = .stopped
        updatePlaybackCommands()
        updateNavigationAvailability(canGoPrevious: false, canGoNext: false)
    }

    func shutdown() {
        finishSession()
        let commands = MPRemoteCommandCenter.shared()
        for (command, target) in commandTargets {
            command.removeTarget(target)
        }
        commandTargets.removeAll()
        commands.previousTrackCommand.isEnabled = false
        commands.nextTrackCommand.isEnabled = false
        onPrevious = nil
        onNext = nil
        onReplay = nil
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        updateAfterSpeechEnds(utterance)
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        updateAfterSpeechEnds(utterance)
    }

    private func addTarget(
        for command: MPRemoteCommand,
        action: @escaping @MainActor () -> Void
    ) {
        let target = command.addTarget { _ in
            Task { @MainActor in
                action()
            }
            return .success
        }
        commandTargets.append((command, target))
    }

    private func pause() {
        guard synthesizer.isSpeaking,
              synthesizer.pauseSpeaking(at: .immediate) else {
            return
        }
        isPaused = true
        setPlaybackState(.paused, rate: 0)
    }

    private func playOrReplay() {
        if isPaused {
            guard synthesizer.continueSpeaking() else { return }
            isPaused = false
            setPlaybackState(.playing, rate: 1)
        } else if !synthesizer.isSpeaking {
            onReplay?()
        }
    }

    private func togglePlayPause() {
        if isPaused {
            playOrReplay()
        } else if synthesizer.isSpeaking {
            pause()
        } else {
            playOrReplay()
        }
    }

    private func updateAfterSpeechEnds(_ utterance: AVSpeechUtterance) {
        guard currentUtterance === utterance else { return }
        currentUtterance = nil
        isPaused = false
        setPlaybackState(.stopped, rate: 0)
    }

    private func setPlaybackState(_ state: MPNowPlayingPlaybackState, rate: Double) {
        var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
        info[MPNowPlayingInfoPropertyPlaybackRate] = rate
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = state
    }

    private func updatePlaybackCommands() {
        let commands = MPRemoteCommandCenter.shared()
        commands.playCommand.isEnabled = hasTrack
        commands.pauseCommand.isEnabled = hasTrack
        commands.togglePlayPauseCommand.isEnabled = hasTrack
    }
}

private enum SpeechPlaybackError: LocalizedError {
    case voiceUnavailable

    var errorDescription: String? {
        switch self {
        case .voiceUnavailable:
            "The selected speech voice is unavailable."
        }
    }
}
