import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

/// Main window layout and the track timeline.
struct ContentView: View {
  @EnvironmentObject var model: AudioModel
  @Environment(\.horizontalSizeClass) var horizontalSizeClass
  @State var loopSelectionMode = false
  @State var loopDragStart: Double?
  @State var loopDragEnd: Double?
  @State var loopSelection: (start: Double, end: Double)?
  @State var analysisPresented = false
  @State var autoSpeedPresented = false
  @State var isDropTarget = false
  @State var audioImporterPresented = false
  var body: some View {
    Group {
      #if os(iOS)
        if horizontalSizeClass == .compact {
          compactLayout
        } else {
          wideLayout
        }
      #else
        wideLayout
      #endif
    }
    .background(windowBackground)
    #if os(macOS)
      .overlay {
        if isDropTarget {
          Text("Drop an audio file to open it")
          .font(.headline)
          .padding(.horizontal, 22).padding(.vertical, 14)
          .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
          .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.accentColor, lineWidth: 2))
          .allowsHitTesting(false)
        }
      }
      .onDrop(of: [UTType.fileURL], isTargeted: $isDropTarget, perform: loadDroppedAudio)
    #endif
    #if os(iOS)
      .fileImporter(
        isPresented: $audioImporterPresented,
        allowedContentTypes: [.audio, .movie],
        allowsMultipleSelection: false,
        onCompletion: handleAudioImport)
    #endif
    .sheet(isPresented: $analysisPresented) {
      #if os(macOS)
        analysisPanel.frame(width: 360, height: 620).padding(20)
      #else
        ScrollView { analysisPanel }.padding(16)
      #endif
    }
    .sheet(isPresented: $autoSpeedPresented) {
      #if os(macOS)
        autoSpeedPanel.frame(width: 380, height: 390).padding(20)
      #else
        autoSpeedPanel.padding(16)
      #endif
    }
    .alert(
      "Error",
      isPresented: Binding(
        get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })
    ) {
      Button("OK") { model.errorMessage = nil }
    } message: {
      Text(model.errorMessage ?? "")
    }
  }
  private var wideLayout: some View {
    VStack(spacing: 0) {
      header
      Divider()
      controls.padding(.horizontal, 24).padding(.vertical, 12)
      Divider()
      timeline.frame(maxHeight: .infinity)
      Divider()
      HStack(alignment: .top, spacing: 0) {
        loopPanel.frame(maxWidth: .infinity)
        Divider()
        markerPanel.frame(maxWidth: .infinity)
      }.frame(height: 190)
    }
  }
  private var compactLayout: some View {
    VStack(spacing: 6) {
      header
      compactControls
      timeline
      TabView {
        loopPanel.tabItem { Label("Loops", systemImage: "repeat") }
        markerPanel.tabItem { Label("Markers", systemImage: "mappin.and.ellipse") }
      }
    }
  }
  private var windowBackground: Color {
    #if os(macOS)
      Color(nsColor: .windowBackgroundColor)
    #else
      Color(uiColor: .systemBackground)
    #endif
  }
  private var header: some View {
    HStack(spacing: 14) {
      Image(systemName: "waveform.path").font(.system(size: 20, weight: .semibold)).foregroundStyle(
        Color.accentColor)
      VStack(alignment: .leading, spacing: 2) {
        Text("Riffnote").font(.headline)
        Text(model.title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
      }
      Spacer()
      Button {
        analysisPresented = true
      } label: {
        if horizontalSizeClass == .compact {
          Image(systemName: "slider.horizontal.3")
        } else {
          Label("Analysis", systemImage: "slider.horizontal.3")
        }
      }
      .accessibilityLabel("Analysis")
      Button {
        #if os(macOS)
          model.openFile()
        #else
          audioImporterPresented = true
        #endif
      } label: {
        if horizontalSizeClass == .compact {
          Image(systemName: "folder")
        } else {
          Label("Open Audio", systemImage: "folder")
        }
      }
      .accessibilityLabel("Open Audio")
      .keyboardShortcut("o", modifiers: .command)
      .buttonStyle(.borderedProminent)
    }.padding(.horizontal, 24).padding(.vertical, 12)
  }
  #if os(macOS)
    private func loadDroppedAudio(_ providers: [NSItemProvider]) -> Bool {
      guard
        let provider = providers.first(where: {
          $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
        })
      else { return false }
      provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
        let url: URL?
        if let droppedURL = item as? URL {
          url = droppedURL
        } else if let data = item as? Data {
          url = URL(dataRepresentation: data, relativeTo: nil)
        } else {
          url = nil
        }
        guard let url else { return }
        Task { @MainActor in model.load(url) }
      }
      return true
    }
  #endif
  #if os(iOS)
    private func handleAudioImport(_ result: Result<[URL], Error>) {
      switch result {
      case .success(let urls):
        if let url = urls.first { model.load(url) }
      case .failure(let error):
        guard (error as NSError).code != NSUserCancelledError else { return }
        model.errorMessage = error.localizedDescription
      }
    }
  #endif
  private var timeline: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("TRACK").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        Spacer()
        if model.duration > 0 {
          Button {
            loopSelectionMode.toggle()
            loopDragStart = nil
            loopDragEnd = nil
            loopSelection = nil
          } label: {
            Label(
              loopSelectionMode ? "Cancel" : "Select Section",
              systemImage: loopSelectionMode ? "xmark" : "repeat")
          }.controlSize(.small).tint(loopSelectionMode ? .orange : .accentColor)
        }
        if loopSelectionMode {
          Button {
            createSelectedLoop()
          } label: {
            Label("Create Loop", systemImage: "repeat")
          }.controlSize(.small).buttonStyle(.borderedProminent).disabled(loopSelection == nil)
        }
        if horizontalSizeClass != .compact {
          Text(
            loopSelectionMode
              ? "Drag across the track, then click Create Loop" : "Click the waveform to seek"
          ).font(.caption).foregroundStyle(.tertiary)
        }
      }
      if horizontalSizeClass == .compact {
        Text(
          loopSelectionMode ? "Drag across the track to create a loop" : "Tap the waveform to seek"
        )
        .font(.caption).foregroundStyle(.tertiary).lineLimit(1)
      }
      GeometryReader { proxy in
        ZStack(alignment: .leading) {
          RoundedRectangle(cornerRadius: 8).fill(Color(white: 0.075))
          if model.waveformData.isEmpty {
            ContentUnavailableView(
              "Open an Audio File", systemImage: "waveform",
              description: Text("Load an audio file to get started")
            ).foregroundStyle(.white.opacity(0.7))
          } else {
            Canvas { context, size in
              let values = model.waveformData
              let rulerHeight: CGFloat = 25
              let waveHeight = size.height - rulerHeight
              let mid = waveHeight / 2
              let step = size.width / CGFloat(values.count)
              for (i, value) in values.enumerated() {
                let x = CGFloat(i) * step
                let h = max(1, CGFloat(value) * mid * 0.9)
                context.fill(
                  Path(
                    roundedRect: CGRect(
                      x: x, y: mid - h, width: max(1, step * 0.75), height: h * 2), cornerRadius: 1),
                  with: .color(.accentColor.opacity(0.8)))
              }
              if let loop = model.activeLoop {
                let a = size.width * CGFloat(loop.start / max(model.duration, 0.001))
                let b = size.width * CGFloat(loop.end / max(model.duration, 0.001))
                context.fill(
                  Path(CGRect(x: a, y: 0, width: max(0, b - a), height: waveHeight)),
                  with: .color(.green.opacity(0.12)))
              }
              if let selection = loopSelection {
                let a = size.width * CGFloat(selection.start / max(model.duration, 0.001))
                let b = size.width * CGFloat(selection.end / max(model.duration, 0.001))
                context.fill(
                  Path(CGRect(x: a, y: 0, width: max(1, b - a), height: waveHeight)),
                  with: .color(.orange.opacity(0.25)))
              }
              if let first = loopDragStart, let last = loopDragEnd {
                let a = size.width * CGFloat(min(first, last) / max(model.duration, 0.001))
                let b = size.width * CGFloat(max(first, last) / max(model.duration, 0.001))
                context.fill(
                  Path(CGRect(x: a, y: 0, width: max(1, b - a), height: waveHeight)),
                  with: .color(.orange.opacity(0.25)))
              }
              for marker in model.markers {
                let markerX = size.width * CGFloat(marker.time / max(model.duration, 0.001))
                var markerPath = Path()
                markerPath.move(to: CGPoint(x: markerX, y: 0))
                markerPath.addLine(to: CGPoint(x: markerX, y: waveHeight))
                context.stroke(markerPath, with: .color(.orange), lineWidth: 1.5)
              }
              let playheadX = size.width * CGFloat(model.position / max(model.duration, 0.001))
              var playhead = Path()
              playhead.move(to: CGPoint(x: playheadX, y: 0))
              playhead.addLine(to: CGPoint(x: playheadX, y: waveHeight))
              context.stroke(playhead, with: .color(.yellow), lineWidth: 2)
              context.fill(
                Path(ellipseIn: CGRect(x: playheadX - 4, y: 0, width: 8, height: 8)),
                with: .color(.yellow))

              var ruler = Path()
              ruler.move(to: CGPoint(x: 0, y: waveHeight))
              ruler.addLine(to: CGPoint(x: size.width, y: waveHeight))
              context.stroke(ruler, with: .color(.white.opacity(0.25)), lineWidth: 1)
              let interval: Double =
                model.duration <= 90
                ? 5
                : model.duration <= 300
                  ? 10 : model.duration <= 900 ? 30 : model.duration <= 3600 ? 60 : 300
              var tick = 0.0
              while tick <= model.duration {
                let tickX = size.width * CGFloat(tick / max(model.duration, 0.001))
                let major = tick.truncatingRemainder(dividingBy: interval * 2) == 0
                var tickPath = Path()
                tickPath.move(to: CGPoint(x: tickX, y: waveHeight))
                tickPath.addLine(to: CGPoint(x: tickX, y: waveHeight + (major ? 8 : 4)))
                context.stroke(tickPath, with: .color(.white.opacity(0.35)), lineWidth: 1)
                if major {
                  let label = Text(time(tick)).font(.system(size: 9, design: .monospaced))
                    .foregroundColor(.white.opacity(0.65))
                  context.draw(
                    label, at: CGPoint(x: min(max(18, tickX), size.width - 18), y: waveHeight + 17))
                }
                tick += interval
              }
              if model.duration.truncatingRemainder(dividingBy: interval * 2) > 0 {
                let endLabel = Text(time(model.duration)).font(
                  .system(size: 9, design: .monospaced)
                ).foregroundColor(.white.opacity(0.65))
                context.draw(endLabel, at: CGPoint(x: size.width - 18, y: waveHeight + 17))
              }
            }
            .contentShape(Rectangle()).gesture(
              DragGesture(minimumDistance: 0)
                .onChanged { g in
                  let time = min(
                    model.duration, max(0, model.duration * Double(g.location.x / proxy.size.width))
                  )
                  if loopSelectionMode {
                    if loopDragStart == nil { loopDragStart = time }
                    loopDragEnd = time
                  } else {
                    model.seek(time)
                  }
                }
                .onEnded { g in
                  guard loopSelectionMode, let start = loopDragStart else { return }
                  let end = min(
                    model.duration, max(0, model.duration * Double(g.location.x / proxy.size.width))
                  )
                  if abs(end - start) >= 0.1 { loopSelection = (min(start, end), max(start, end)) }
                  loopDragStart = nil
                  loopDragEnd = nil
                })
          }
        }
      }.frame(minHeight: 190, maxHeight: .infinity)
      HStack {
        Text("Click the track to seek").font(.caption2).foregroundStyle(.tertiary)
        Spacer()
        Text("\(model.markers.count) markers · \(model.loops.count) loops").font(.caption2)
          .foregroundStyle(.tertiary)
      }
    }.padding(18)
  }
}
