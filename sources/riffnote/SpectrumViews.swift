import SwiftUI

struct SpectrumView: View {
  let values: [Double]
  var body: some View {
    GeometryReader { geo in
      Canvas { context, size in
        for i in 0..<12 {
          let y = size.height * CGFloat(i) / 11
          var line = Path()
          line.move(to: CGPoint(x: 0, y: y))
          line.addLine(to: CGPoint(x: size.width, y: y))
          context.stroke(line, with: .color(.secondary.opacity(0.12)), lineWidth: 1)
        }
        guard values.count == 96 else { return }
        let w = size.width / CGFloat(values.count)
        for i in values.indices {
          let h = CGFloat(values[i]) * size.height
          let rect = CGRect(x: CGFloat(i) * w, y: size.height - h, width: max(1, w - 1), height: h)
          context.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(.cyan.opacity(0.8)))
        }
      }
    }
    #if os(macOS)
      .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
    #else
      .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 6))
    #endif
  }
}
struct PianoKeyboard: View {
  let spectrum: [Double]
  private let black = Set([1, 3, 6, 8, 10])
  var body: some View {
    GeometryReader { geo in
      let width = geo.size.width / 14
      ZStack(alignment: .topLeading) {
        HStack(spacing: 1) {
          ForEach(0..<14, id: \.self) { i in
            let midi = 48 + i
            Rectangle().fill(Color.white).overlay(
              Rectangle().stroke(Color.gray.opacity(0.6), lineWidth: 1)
            ).overlay(alignment: .bottom) {
              if i % 2 == 0 {
                Text(noteName(midi)).font(.system(size: 8)).foregroundStyle(.secondary).padding(
                  .bottom, 3)
              }
            }.overlay {
              if spectrum.count > midi - 24 && spectrum[midi - 24] > 0.15 {
                Rectangle().fill(Color.accentColor.opacity(0.28))
              }
            }
          }
        }
        ForEach(0..<14, id: \.self) { i in
          let pitchClass = (48 + i) % 12
          if black.contains(pitchClass) {
            let x = CGFloat(i + 1) * width - width * 0.33
            Rectangle().fill(Color.black).frame(width: width * 0.66, height: geo.size.height * 0.62)
              .offset(x: x)
          }
        }
      }.clipShape(RoundedRectangle(cornerRadius: 4))
    }
  }
  private func noteName(_ midi: Int) -> String {
    ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"][midi % 12]
  }
}
