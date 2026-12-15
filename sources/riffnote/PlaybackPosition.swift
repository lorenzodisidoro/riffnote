import Foundation

/// Maps elapsed wall-clock time onto a source-audio position.
enum PlaybackPosition {
  static func advanced(
    from startPosition: Double,
    elapsedSeconds: Double,
    speed: Double,
    duration: Double
  ) -> Double {
    min(duration, startPosition + elapsedSeconds * speed)
  }
}
