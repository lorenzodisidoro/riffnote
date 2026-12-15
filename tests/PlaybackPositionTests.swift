import XCTest

@testable import Riffnote

final class PlaybackPositionTests: XCTestCase {
  func testPositionAdvancesAtHalfSpeed() {
    let position = PlaybackPosition.advanced(
      from: 4, elapsedSeconds: 3, speed: 0.5, duration: 20)

    XCTAssertEqual(position, 5.5, accuracy: 0.0001)
  }

  func testPositionAdvancesAtDoubleSpeed() {
    let position = PlaybackPosition.advanced(
      from: 4, elapsedSeconds: 3, speed: 2, duration: 20)

    XCTAssertEqual(position, 10, accuracy: 0.0001)
  }

  func testPositionStopsAtTrackDuration() {
    let position = PlaybackPosition.advanced(
      from: 9, elapsedSeconds: 2, speed: 2, duration: 10)

    XCTAssertEqual(position, 10, accuracy: 0.0001)
  }
}
