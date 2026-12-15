import XCTest

@testable import Riffnote

final class SessionDataTests: XCTestCase {
  func testDecodesSessionsWrittenBeforeTempoSettingsExisted() throws {
    let legacyData = Data(#"{"markers":[],"loops":[]}"#.utf8)

    let session = try JSONDecoder().decode(SessionData.self, from: legacyData)

    XCTAssertTrue(session.markers.isEmpty)
    XCTAssertTrue(session.loops.isEmpty)
    XCTAssertNil(session.autoSpeedSettings)
    XCTAssertNil(session.bpm)
    XCTAssertNil(session.metronomeEnabled)
  }
}
