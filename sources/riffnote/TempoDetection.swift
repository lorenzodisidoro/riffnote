import Foundation

enum TempoDetection {
    /// Estimates tempo from a mono onset-strength envelope. The input is sampled at `sampleRate`.
    static func estimate(samples: [Float], sampleRate: Double) -> (bpm: Double, confidence: Double)? {
        guard sampleRate > 0, samples.count > 2048 else { return nil }
        let hop = 512
        var energy: [Double] = []
        energy.reserveCapacity(samples.count / hop)
        var previous = 0.0
        for start in stride(from: 0, to: samples.count - hop, by: hop) {
            var sum = 0.0
            for index in start..<(start + hop) { sum += Double(samples[index]) * Double(samples[index]) }
            let rms = sqrt(sum / Double(hop))
            energy.append(max(0, rms - previous))
            previous = rms
        }
        guard energy.count > 8, (energy.max() ?? 0) > 1e-7 else { return nil }
        let mean = energy.reduce(0, +) / Double(energy.count)
        let centered = energy.map { $0 - mean }
        let envelopeRate = sampleRate / Double(hop)
        var bestLag = 0
        var bestScore = -Double.infinity
        var scores: [Double] = []
        for lag in Int(envelopeRate * 60 / 200)...Int(envelopeRate * 60 / 55) {
            guard lag < centered.count else { break }
            var score = 0.0
            for i in 0..<(centered.count - lag) { score += centered[i] * centered[i + lag] }
            scores.append(score)
            if score > bestScore { bestScore = score; bestLag = lag }
        }
        guard bestLag > 0, bestScore.isFinite else { return nil }
        var bpm = 60 * envelopeRate / Double(bestLag)
        // Prefer a conventional tempo range while retaining half/double-time equivalence.
        while bpm < 70 { bpm *= 2 }
        while bpm > 180 { bpm /= 2 }
        let meanScore = scores.reduce(0, +) / Double(max(1, scores.count))
        let confidence = min(1, max(0, (bestScore - meanScore) / max(abs(bestScore), 1e-12)))
        return (bpm.rounded(), confidence)
    }
}
