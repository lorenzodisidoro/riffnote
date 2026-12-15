import XCTest

@testable import Riffnote

final class AutoSpeedProgressionTests: XCTestCase {
  func testChangesSpeedOnlyAfterConfiguredRepeatCount() {
    var progression = LoopSpeedProgression()
    let settings = AutoSpeedSettings(
      isEnabled: true, direction: .increase, repetitionsPerStep: 2, stepPercent: 5,
      minimumSpeed: 0.25, maximumSpeed: 2)

    XCTAssertNil(progression.completedLoop(currentSpeed: 1, settings: settings))
    XCTAssertEqual(
      progression.completedLoop(currentSpeed: 1, settings: settings) ?? 0, 1.05, accuracy: 0.0001)
  }

  func testDecreaseModeAndMinimumLimit() {
    var progression = LoopSpeedProgression()
    let settings = AutoSpeedSettings(
      isEnabled: true, direction: .decrease, repetitionsPerStep: 1, stepPercent: 20,
      minimumSpeed: 0.5, maximumSpeed: 2)

    XCTAssertEqual(
      progression.completedLoop(currentSpeed: 0.6, settings: settings) ?? 0, 0.5, accuracy: 0.0001)
    XCTAssertNil(progression.completedLoop(currentSpeed: 0.5, settings: settings))
  }

  func testIncreaseModeAndMaximumLimit() {
    var progression = LoopSpeedProgression()
    let settings = AutoSpeedSettings(
      isEnabled: true, direction: .increase, repetitionsPerStep: 1, stepPercent: 20,
      minimumSpeed: 0.25, maximumSpeed: 1.5)

    XCTAssertEqual(
      progression.completedLoop(currentSpeed: 1.4, settings: settings) ?? 0, 1.5, accuracy: 0.0001)
    XCTAssertNil(progression.completedLoop(currentSpeed: 1.5, settings: settings))
  }

  func testDisabledProgressionDoesNotCountOrChangeSpeed() {
    var progression = LoopSpeedProgression()
    var settings = AutoSpeedSettings()
    settings.repetitionsPerStep = 1

    XCTAssertNil(progression.completedLoop(currentSpeed: 1, settings: settings))
    settings.isEnabled = true
    XCTAssertEqual(
      progression.completedLoop(currentSpeed: 1, settings: settings) ?? 0, 1.05, accuracy: 0.0001)
  }

  func testResetClearsPartialRepeatCount() {
    var progression = LoopSpeedProgression()
    let settings = AutoSpeedSettings(isEnabled: true, repetitionsPerStep: 2)
    XCTAssertNil(progression.completedLoop(currentSpeed: 1, settings: settings))
    progression.reset()
    XCTAssertNil(progression.completedLoop(currentSpeed: 1, settings: settings))
  }

  func testProgressionBringsCurrentSpeedInsideConfiguredBounds() {
    var progression = LoopSpeedProgression()
    let settings = AutoSpeedSettings(
      isEnabled: true, direction: .decrease, repetitionsPerStep: 1, stepPercent: 5,
      minimumSpeed: 0.5, maximumSpeed: 1.5)

    XCTAssertEqual(
      progression.completedLoop(currentSpeed: 1.8, settings: settings) ?? 0, 1.45, accuracy: 0.0001)
  }

  func testSettingsDecodeWithDefaultsAndPersistValues() throws {
    let defaults = try JSONDecoder().decode(AutoSpeedSettings.self, from: Data("{}".utf8))
    XCTAssertEqual(defaults, AutoSpeedSettings())

    var custom = AutoSpeedSettings()
    custom.isEnabled = true
    custom.direction = .decrease
    let decoded = try JSONDecoder().decode(
      AutoSpeedSettings.self, from: JSONEncoder().encode(custom))
    XCTAssertEqual(decoded, custom)
  }
}
