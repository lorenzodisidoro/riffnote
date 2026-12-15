import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

#if os(macOS)
  import AppKit
#endif

/// Observable UI state and the shared AVAudioEngine graph.
/// Playback, session, tempo, and analysis operations are grouped in extensions.
@MainActor final class AudioModel: ObservableObject {
  @Published var title = "No Audio Open"
  @Published var duration: Double = 0
  @Published var position: Double = 0
  @Published var isPlaying = false
  @Published var speed: Double = 1
  @Published var volume: Double = 0.8
  @Published var pitch: Double = 0
  @Published var lowGain: Double = 0
  @Published var midGain: Double = 0
  @Published var highGain: Double = 0
  @Published var markers: [Marker] = []
  @Published var loops: [LoopPoint] = []
  @Published var spectrum: [Double] = []
  @Published var errorMessage: String?
  @Published var selectedLoop: UUID?
  @Published var repeatTrack = false
  @Published var autoSpeedSettings = AutoSpeedSettings()
  @Published var bpm: Double = 120
  @Published var bpmIsManual = false
  @Published var metronomeEnabled = false
  @Published var metronomeVolume: Double = 0.7
  var effectiveMetronomeBPM: Double { bpm * speed }
  // These dependencies are shared across the focused AudioModel extensions.
  let engine = AVAudioEngine()
  let player = AVAudioPlayerNode()
  let clickPlayer = AVAudioPlayerNode()
  let timePitch = AVAudioUnitTimePitch()
  let eq = AVAudioUnitEQ(numberOfBands: 3)
  var file: AVAudioFile?
  var timer: Timer?
  var audioURL: URL?
  var playbackStartPosition: Double = 0
  var playbackStartHostTime: UInt64 = 0
  var loopSpeedProgression = LoopSpeedProgression()
  var clickBuffer: AVAudioPCMBuffer?
  var lastScheduledBeat: Int64 = -1
  var waveform: [Float] = []
  #if os(iOS)
    nonisolated(unsafe) var audioSessionObserver: NSObjectProtocol?
    var securityScopedURL: URL?
  #endif
  var bookmarkURL: URL? {
    guard let audioURL else { return nil }
    let key = audioURL.standardizedFileURL.path.data(using: .utf8)!.base64EncodedString()
      .replacingOccurrences(of: "/", with: "_")
    let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("Riffnote", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir.appendingPathComponent(key + ".json")
  }
  init() {
    eq.bands[0].filterType = .lowShelf
    eq.bands[0].frequency = 200
    eq.bands[1].filterType = .parametric
    eq.bands[1].frequency = 1000
    eq.bands[1].bandwidth = 1
    eq.bands[2].filterType = .highShelf
    eq.bands[2].frequency = 5000
    engine.attach(player)
    engine.attach(clickPlayer)
    engine.attach(timePitch)
    engine.attach(eq)
    engine.connect(player, to: timePitch, format: nil)
    engine.connect(timePitch, to: eq, format: nil)
    engine.connect(eq, to: engine.mainMixerNode, format: nil)
    clickBuffer = Self.makeClickBuffer()
    // Give the click player an explicit format. Leaving this connection implicit
    // can make AVAudioEngine renegotiate the mixer format when the second player
    // starts during active playback.
    engine.connect(clickPlayer, to: engine.mainMixerNode, format: clickBuffer?.format)
    clickPlayer.volume = Float(metronomeVolume)
    player.volume = Float(volume)
    #if os(iOS)
      configureAudioSession()
    #endif
    try? engine.start()
    timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
      Task { @MainActor in self?.updatePosition() }
    }
  }
  deinit {
    #if os(iOS)
      if let audioSessionObserver {
        NotificationCenter.default.removeObserver(audioSessionObserver)
      }
      securityScopedURL?.stopAccessingSecurityScopedResource()
    #endif
  }
  func openFile() {
    #if os(macOS)
      let panel = NSOpenPanel()
      panel.allowedContentTypes = [.audio, .movie]
      panel.allowsMultipleSelection = false
      if panel.runModal() == .OK, let url = panel.url { load(url) }
    #endif
  }
  func load(_ url: URL) {
    #if os(iOS)
      let didStartSecurityScope = url.startAccessingSecurityScopedResource()
    #endif
    do {
      let audio = try AVAudioFile(forReading: url)
      player.stop()
      clickPlayer.stop()
      engine.stop()
      try engine.start()
      #if os(iOS)
        if let securityScopedURL { securityScopedURL.stopAccessingSecurityScopedResource() }
        securityScopedURL = didStartSecurityScope ? url : nil
      #endif
      file = audio
      audioURL = url
      title = url.deletingPathExtension().lastPathComponent
      duration = Double(audio.length) / audio.processingFormat.sampleRate
      position = 0
      isPlaying = false
      repeatTrack = false
      waveform = Self.makeWaveform(audio)
      if let path = bookmarkURL, let data = try? Data(contentsOf: path),
        let session = try? JSONDecoder().decode(SessionData.self, from: data)
      {
        markers = session.markers
        loops = session.loops
        autoSpeedSettings = session.autoSpeedSettings ?? AutoSpeedSettings()
        bpm = session.bpm ?? 120
        bpmIsManual = session.bpmIsManual ?? false
        metronomeEnabled = false
        metronomeVolume = min(1, max(0, session.metronomeVolume ?? 0.7))
        clickPlayer.volume = Float(metronomeVolume)
      } else {
        markers = []
        loops = []
        autoSpeedSettings = AutoSpeedSettings()
        bpm = 120
        bpmIsManual = false
        metronomeEnabled = false
        metronomeVolume = 0.7
        clickPlayer.volume = Float(metronomeVolume)
      }
      selectedLoop = nil
      loopSpeedProgression.reset()
      disableAutoSpeedIfUnavailable()
      analyze(at: 0)
    } catch {
      #if os(iOS)
        if didStartSecurityScope { url.stopAccessingSecurityScopedResource() }
      #endif
      errorMessage = "Could not open the file. Make sure it’s a supported audio file and try again."
    }
  }
  private static func makeWaveform(_ file: AVAudioFile) -> [Float] {
    let frames = AVAudioFrameCount(file.length)
    guard frames > 0,
      let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames)
    else { return [] }
    do { try file.read(into: buffer) } catch { return [] }
    guard let channels = buffer.floatChannelData else { return [] }
    let n = Int(buffer.frameLength)
    let hop = max(1, n / 2400)
    var result: [Float] = []
    result.reserveCapacity(2400)
    for start in stride(from: 0, to: n, by: hop) {
      let end = min(start + hop, n)
      var peak: Float = 0
      for i in start..<end {
        for c in 0..<Int(buffer.format.channelCount) { peak = max(peak, abs(channels[c][i])) }
      }
      result.append(peak)
    }
    return result
  }
}
