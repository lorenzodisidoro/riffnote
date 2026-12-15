import Foundation

enum AutoSpeedDirection: String, Codable, CaseIterable {
  case increase
  case decrease
}

/// Per-track rules for changing playback speed after repeated sections.
struct AutoSpeedSettings: Codable, Equatable {
  var isEnabled = false
  var direction: AutoSpeedDirection = .increase
  var repetitionsPerStep = 3
  var stepPercent = 5
  var minimumSpeed = 0.25
  var maximumSpeed = 2.0

  private enum CodingKeys: String, CodingKey {
    case isEnabled, direction, repetitionsPerStep, stepPercent, minimumSpeed, maximumSpeed
  }

  init() {}

  init(
    isEnabled: Bool = false, direction: AutoSpeedDirection = .increase, repetitionsPerStep: Int = 3,
    stepPercent: Int = 5, minimumSpeed: Double = 0.25, maximumSpeed: Double = 2.0
  ) {
    self.isEnabled = isEnabled
    self.direction = direction
    self.repetitionsPerStep = repetitionsPerStep
    self.stepPercent = stepPercent
    self.minimumSpeed = minimumSpeed
    self.maximumSpeed = maximumSpeed
  }

  init(from decoder: Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    isEnabled = try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
    direction = try values.decodeIfPresent(AutoSpeedDirection.self, forKey: .direction) ?? .increase
    repetitionsPerStep = try values.decodeIfPresent(Int.self, forKey: .repetitionsPerStep) ?? 3
    stepPercent = try values.decodeIfPresent(Int.self, forKey: .stepPercent) ?? 5
    minimumSpeed = try values.decodeIfPresent(Double.self, forKey: .minimumSpeed) ?? 0.25
    maximumSpeed = try values.decodeIfPresent(Double.self, forKey: .maximumSpeed) ?? 2.0
  }
}

/// Counts completed repeats and returns a speed only when a step is due.
struct LoopSpeedProgression {
  private(set) var repetitions = 0

  mutating func reset() { repetitions = 0 }

  mutating func completedLoop(currentSpeed: Double, settings: AutoSpeedSettings) -> Double? {
    guard settings.isEnabled else { return nil }
    repetitions += 1
    let threshold = max(1, settings.repetitionsPerStep)
    guard repetitions >= threshold else { return nil }
    repetitions = 0

    let minimum = min(settings.minimumSpeed, settings.maximumSpeed)
    let maximum = max(settings.minimumSpeed, settings.maximumSpeed)
    let delta = max(0, Double(settings.stepPercent)) / 100
    let boundedSpeed = min(max(currentSpeed, minimum), maximum)
    let candidate = settings.direction == .increase ? boundedSpeed + delta : boundedSpeed - delta
    let adjusted = min(max(candidate, minimum), maximum)
    return adjusted == currentSpeed ? nil : adjusted
  }
}
