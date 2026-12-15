import XCTest

@testable import Riffnote

final class TempoDetectionTests: XCTestCase {
  func testFindsSyntheticBeatPeriod() {
    let sampleRate = 11_025.0
    var samples = [Float](repeating: 0, count: Int(sampleRate * 12))
    for beat in stride(from: 0, to: samples.count, by: Int(sampleRate * 60 / 120)) {
      for offset in 0..<min(300, samples.count - beat) {
        samples[beat + offset] += Float(
          exp(-Double(offset) / 55) * sin(2 * .pi * 1_200 * Double(offset) / sampleRate))
      }
    }

    let estimate = TempoDetection.estimate(samples: samples, sampleRate: sampleRate)

    XCTAssertEqual(estimate?.bpm ?? 0, 120, accuracy: 3)
    XCTAssertGreaterThan(estimate?.confidence ?? 0, 0)
  }

  func testRejectsSilence() {
    XCTAssertNil(
      TempoDetection.estimate(samples: [Float](repeating: 0, count: 44_100), sampleRate: 44_100))
  }
}
