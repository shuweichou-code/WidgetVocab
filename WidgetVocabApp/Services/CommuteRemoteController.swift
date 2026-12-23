import Foundation
import MediaPlayer

/// Connects iPhone Bluetooth / CarPlay steering-wheel media controls (Play/Pause, Next, Previous)
/// to Driving Commute Mode without requiring Apple's restricted CarPlay UI entitlement.
@MainActor
final class CommuteRemoteController {
    static let shared = CommuteRemoteController()

    private var isActive = false
    private var onPrimaryAction: (() -> Void)?
    private var onNextAction: (() -> Void)?
    private var onPreviousAction: (() -> Void)?

    private init() {}

    func activate(
        title: String,
        subtitle: String,
        onPrimary: @escaping () -> Void,
        onNext: @escaping () -> Void,
        onPrevious: @escaping () -> Void
    ) {
        self.onPrimaryAction = onPrimary
        self.onNextAction = onNext
        self.onPreviousAction = onPrevious

        let center = MPRemoteCommandCenter.shared()
        if !isActive {
            center.togglePlayPauseCommand.isEnabled = true
            center.playCommand.isEnabled = true
            center.pauseCommand.isEnabled = true
            center.nextTrackCommand.isEnabled = true
            center.previousTrackCommand.isEnabled = true

            center.togglePlayPauseCommand.addTarget { [weak self] _ in
                Task { @MainActor in self?.onPrimaryAction?() }
                return .success
            }
            center.playCommand.addTarget { [weak self] _ in
                Task { @MainActor in self?.onPrimaryAction?() }
                return .success
            }
            center.pauseCommand.addTarget { [weak self] _ in
                Task { @MainActor in self?.onPrimaryAction?() }
                return .success
            }
            center.nextTrackCommand.addTarget { [weak self] _ in
                Task { @MainActor in self?.onNextAction?() }
                return .success
            }
            center.previousTrackCommand.addTarget { [weak self] _ in
                Task { @MainActor in self?.onPreviousAction?() }
                return .success
            }
            isActive = true
        }

        updateNowPlaying(title: title, subtitle: subtitle)
    }

    func updateNowPlaying(title: String, subtitle: String) {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: subtitle,
            MPMediaItemPropertyAlbumTitle: "WidgetVocab 通勤實戰",
            MPNowPlayingInfoPropertyPlaybackRate: 1.0
        ]
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    func deactivate() {
        guard isActive else { return }
        let center = MPRemoteCommandCenter.shared()
        center.togglePlayPauseCommand.removeTarget(nil)
        center.playCommand.removeTarget(nil)
        center.pauseCommand.removeTarget(nil)
        center.nextTrackCommand.removeTarget(nil)
        center.previousTrackCommand.removeTarget(nil)
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        onPrimaryAction = nil
        onNextAction = nil
        onPreviousAction = nil
        isActive = false
    }
}
