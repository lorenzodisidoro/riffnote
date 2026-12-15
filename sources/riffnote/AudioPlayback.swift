import AVFoundation

extension AudioModel {
  /// Playback controls and position tracking, based on host-clock time.
  func togglePlayback() { isPlaying ? pause() : play() }
  func play() {
    guard let file else { return }
    if !engine.isRunning { try? engine.start() }
    if !player.isPlaying {
      // A player node that reached the end of its scheduled buffer can still
      // retain its completed render timeline. Reset it before queuing a fresh
      // buffer so playback starts from a clean sample-time origin.
      player.stop()
      clickPlayer.stop()
      if position >= duration { position = 0 }
      let frame = AVAudioFramePosition(position * file.processingFormat.sampleRate)
      guard let buffer = readBuffer(from: frame) else { return }
      playbackStartPosition = position
      lastScheduledBeat = -1
      player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
      playbackStartHostTime = 0
      player.play()
      isPlaying = true
    }
  }
  private func readBuffer(from frame: AVAudioFramePosition) -> AVAudioPCMBuffer? {
    guard let file else { return nil }
    let remaining = max(0, file.length - frame)
    let count = AVAudioFrameCount(
      min(
        remaining,
        AVAudioFramePosition(file.processingFormat.sampleRate * max(0.1, duration - position))))
    guard count > 0,
      let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count)
    else { return nil }
    do {
      file.framePosition = frame
      try file.read(into: buffer)
      return buffer
    } catch { return nil }
  }
  func pause() {
    player.pause()
    clickPlayer.pause()
    isPlaying = false
  }
  func seek(_ time: Double) {
    loopSpeedProgression.reset()
    clickPlayer.stop()
    lastScheduledBeat = -1
    position = min(max(0, time), duration)
    analyze(at: position)
    guard isPlaying else { return }
    player.stop()
    isPlaying = false
    if position < duration { play() }
  }
  func updatePosition() {
    guard isPlaying, let nodeTime = player.lastRenderTime,
      let playerTime = player.playerTime(forNodeTime: nodeTime)
    else { return }
    if playbackStartHostTime == 0 { playbackStartHostTime = nodeTime.hostTime }
    let elapsed =
      nodeTime.hostTime >= playbackStartHostTime
      ? AVAudioTime.seconds(forHostTime: nodeTime.hostTime - playbackStartHostTime)
      : 0
    position = PlaybackPosition.advanced(
      from: playbackStartPosition,
      elapsedSeconds: elapsed,
      speed: speed,
      duration: duration)
    scheduleNextMetronomeClick(nodeTime: nodeTime, playerTime: playerTime)
    if let loop = activeLoop, position >= loop.end {
      player.stop()
      clickPlayer.stop()
      lastScheduledBeat = -1
      position = loop.start
      isPlaying = false
      if let nextSpeed = loopSpeedProgression.completedLoop(
        currentSpeed: speed, settings: autoSpeedSettings)
      {
        setSpeed(nextSpeed)
      }
      play()
      return
    }
    if position >= duration {
      if repeatTrack {
        player.stop()
        clickPlayer.stop()
        position = 0
        isPlaying = false
        if let nextSpeed = loopSpeedProgression.completedLoop(
          currentSpeed: speed, settings: autoSpeedSettings)
        {
          setSpeed(nextSpeed)
        }
        play()
      } else {
        pause()
        position = duration
      }
    }
  }
  func setSpeed(_ value: Double) {
    if isPlaying, let nodeTime = player.lastRenderTime {
      updatePosition()
      playbackStartPosition = position
      playbackStartHostTime = player.lastRenderTime?.hostTime ?? nodeTime.hostTime
    }
    speed = value
    timePitch.rate = Float(value)
    clickPlayer.stop()
    lastScheduledBeat = -1
  }
}
