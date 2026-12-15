import AVFoundation
import Accelerate

extension AudioModel {
  /// Computes the spectrum snapshot consumed by the analysis views.
  func analyze(at time: Double) {
    guard let file else {
      spectrum = []
      return
    }
    let rate = file.processingFormat.sampleRate
    let size = 4096
    guard
      let buffer = readRawSegment(file: file, at: AVAudioFramePosition(time * rate), count: size),
      let channel = buffer.floatChannelData?[0]
    else { return }
    var samples = Array(
      UnsafeBufferPointer(start: channel, count: min(size, Int(buffer.frameLength))))
    if samples.count < size { samples += Array(repeating: 0, count: size - samples.count) }
    var window = [Float](repeating: 0, count: size)
    vDSP_hann_window(&window, vDSP_Length(size), Int32(vDSP_HANN_NORM))
    vDSP_vmul(samples, 1, window, 1, &samples, 1, vDSP_Length(size))
    let half = size / 2
    var real = [Float](repeating: 0, count: half)
    var imag = [Float](repeating: 0, count: half)
    for k in 1..<half {
      var re: Float = 0
      var im: Float = 0
      for n in 0..<size {
        let a = 2 * Float.pi * Float(k * n) / Float(size)
        re += samples[n] * cos(a)
        im -= samples[n] * sin(a)
      }
      real[k] = re
      imag[k] = im
    }
    var mags = [Double](repeating: 0, count: 96)
    for midi in 24...119 {
      let hz = 440 * pow(2, Double(midi - 69) / 12)
      let bin = min(half - 1, max(1, Int(hz * Double(size) / rate)))
      mags[midi - 24] = Double(hypot(real[bin], imag[bin]))
    }
    let maxMag = max(mags.max() ?? 1, 0.000001)
    spectrum = mags.map { min(1, $0 / maxMag) }
  }
  private func readRawSegment(file: AVAudioFile, at position: AVAudioFramePosition, count: Int)
    -> AVAudioPCMBuffer?
  {
    let p = min(max(0, position), max(0, file.length - 1))
    guard
      let b = AVAudioPCMBuffer(
        pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(count))
    else { return nil }
    do {
      file.framePosition = p
      try file.read(into: b)
      return b
    } catch { return nil }
  }
  var waveformData: [Float] { waveform }
  var activeLoop: LoopPoint? { loops.first(where: { $0.id == selectedLoop }) }
}
