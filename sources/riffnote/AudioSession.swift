#if os(iOS)
  import AVFAudio
  import Foundation

  extension AudioModel {
    /// Configures playback audio and pauses when iOS takes audio focus away.
    func configureAudioSession() {
      let session = AVAudioSession.sharedInstance()
      do {
        try session.setCategory(.playback, mode: .default, options: [.allowBluetoothA2DP])
        try session.setActive(true)
      } catch {
        errorMessage = "Audio playback could not be configured on this device."
      }

      audioSessionObserver = NotificationCenter.default.addObserver(
        forName: AVAudioSession.interruptionNotification,
        object: session,
        queue: .main
      ) { [weak self] notification in
        guard
          let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
          AVAudioSession.InterruptionType(rawValue: rawType) == .began
        else { return }

        // Require an explicit user action before resuming after a call or Siri.
        Task { @MainActor in self?.pause() }
      }
    }
  }
#endif
