import Foundation

/// A saved point in a track timeline.
struct Marker: Codable, Identifiable {
  var id = UUID()
  var time: Double
  var label: String
}

/// A named section that can be selected for repetition.
struct LoopPoint: Codable, Identifiable {
  var id = UUID()
  var name: String
  var start: Double
  var end: Double
}

/// Per-track state persisted beside the audio file's bookmark.
struct SessionData: Codable {
  var markers: [Marker] = []
  var loops: [LoopPoint] = []
  var autoSpeedSettings: AutoSpeedSettings? = nil
  var bpm: Double? = nil
  var bpmIsManual: Bool? = nil
  var metronomeEnabled: Bool? = nil
  var metronomeVolume: Double? = nil
}
