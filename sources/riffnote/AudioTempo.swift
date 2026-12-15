import AVFoundation

extension AudioModel {
  /// Tempo estimation and optional metronome playback.
  func setBPM(_ value: Double, manual: Bool = true) {
    bpm = min(300, max(30, value.isFinite ? value : 120))
    bpmIsManual = manual
    lastScheduledBeat = -1
    clickPlayer.stop()
    save()
  }
  func detectBPM() -> (bpm: Double, confidence: Double)? {
    guard let file else { return nil }
    let format = file.processingFormat
    let chunkFrames: AVAudioFrameCount = 65_536
    var samples: [Float] = []
    var frame: AVAudioFramePosition = 0
    let originalFrame = file.framePosition
    defer { file.framePosition = originalFrame }
    do {
      while frame < file.length {
        let count = AVAudioFrameCount(min(AVAudioFramePosition(chunkFrames), file.length - frame))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else {
          return nil
        }
        file.framePosition = frame
        try file.read(into: buffer)
        guard let channels = buffer.floatChannelData else { return nil }
        let channelCount = Int(format.channelCount)
        for i in stride(from: 0, to: Int(buffer.frameLength), by: 4) {
          var value: Float = 0
          for channel in 0..<channelCount { value += channels[channel][i] }
          samples.append(value / Float(channelCount))
        }
        frame += AVAudioFramePosition(buffer.frameLength)
      }
    } catch { return nil }
    guard let result = TempoDetection.estimate(samples: samples, sampleRate: format.sampleRate / 4)
    else { return nil }
    return result
  }
  func setMetronomeEnabled(_ enabled: Bool) {
    metronomeEnabled = enabled
    lastScheduledBeat = -1
    if !enabled { clickPlayer.stop() }
    save()
  }
  func setMetronomeVolume(_ value: Double) {
    metronomeVolume = min(1, max(0, value.isFinite ? value : 0.7))
    clickPlayer.volume = Float(metronomeVolume)
    save()
  }
  func saveTempoSettings() { save() }
  func scheduleNextMetronomeClick(nodeTime: AVAudioTime, playerTime: AVAudioTime) {
    guard metronomeEnabled, let clickBuffer, bpm > 0 else { return }
    let secondsPerBeat = 60 / bpm
    let beat = Int64(floor(position / secondsPerBeat)) + 1
    guard beat != lastScheduledBeat else { return }
    let secondsUntilBeat = max(0, Double(beat) * secondsPerBeat - position) / max(speed, 0.01)
    // Both player nodes share the engine's host clock. Schedule against the
    // playback node's render time so enabling the click during playback stays
    // synchronized without changing the engine graph.
    let hostTicks = AVAudioTime.hostTime(forSeconds: secondsUntilBeat)
    let targetHostTime = nodeTime.hostTime.addingReportingOverflow(hostTicks)
    guard !targetHostTime.overflow else { return }
    let when = AVAudioTime(hostTime: targetHostTime.partialValue)
    clickPlayer.scheduleBuffer(clickBuffer, at: when, options: [], completionHandler: nil)
    if !clickPlayer.isPlaying { clickPlayer.play() }
    lastScheduledBeat = beat
    _ = playerTime
  }
  static func makeClickBuffer() -> AVAudioPCMBuffer? {
    let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    let length = 2_205
    guard
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(length)),
      let channel = buffer.floatChannelData?[0]
    else { return nil }
    buffer.frameLength = AVAudioFrameCount(length)
    for i in 0..<length {
      channel[i] = Float(exp(-Double(i) / 400) * sin(2 * .pi * 1_600 * Double(i) / 44_100) * 0.35)
    }
    return buffer
  }
}
