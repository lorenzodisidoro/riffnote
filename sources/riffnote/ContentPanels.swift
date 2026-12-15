import SwiftUI

extension ContentView {
  // Supporting panels live separately to keep the main window and timeline focused.
  var markerPanel: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("Markers").font(.subheadline.weight(.semibold))
        Spacer()
        Button {
          model.addMarker()
        } label: {
          Image(systemName: "plus")
        }.help("Add a marker at the current position")
      }
      if model.markers.isEmpty {
        Text("Add reference points to the track.").font(.caption).foregroundStyle(.tertiary)
          .padding(.top, 8)
      }
      List {
        ForEach(model.markers) { marker in
          HStack(spacing: 8) {
            Button {
              model.jumpMarker(marker)
            } label: {
              Text(time(marker.time)).font(.system(.caption, design: .monospaced)).foregroundStyle(
                .secondary)
            }.buttonStyle(.plain)
            TextField(
              "Name", text: Binding(get: { marker.label }, set: { model.rename(marker, to: $0) })
            ).textFieldStyle(.plain).font(.caption)
            Spacer(minLength: 0)
            Button {
              model.delete(marker)
            } label: {
              Image(systemName: "xmark").font(.caption2).foregroundStyle(.secondary)
            }.buttonStyle(.plain)
          }
        }
      }.listStyle(.plain)
    }.padding(14)
  }
  var loopPanel: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("Loops").font(.subheadline.weight(.semibold))
        Spacer()
      }
      if model.loops.isEmpty {
        Text("Save sections to repeat while practicing.").font(.caption).foregroundStyle(.tertiary)
          .padding(.top, 8)
      }
      List {
        ForEach(model.loops) { loop in
          HStack(spacing: 8) {
            Button {
              model.selectLoop(loop)
            } label: {
              Image(systemName: model.selectedLoop == loop.id ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(model.selectedLoop == loop.id ? .green : .secondary)
            }.buttonStyle(.plain).help(
              model.selectedLoop == loop.id ? "Loop in use" : "Use this loop")
            TextField(
              "Loop name",
              text: Binding(get: { loop.name }, set: { model.updateLoopName(loop, $0) })
            ).textFieldStyle(.plain).font(.caption)
            if model.selectedLoop == loop.id {
              Text("In Use").font(.caption2.weight(.medium)).foregroundStyle(.green)
            }
            Text("\(time(loop.start))–\(time(loop.end))").font(
              .system(size: 9, design: .monospaced)
            ).foregroundStyle(.tertiary)
            Button {
              model.removeLoop(loop)
            } label: {
              Image(systemName: "xmark").font(.caption2).foregroundStyle(.secondary)
            }.buttonStyle(.plain)
          }.padding(.vertical, 2).listRowBackground(
            model.selectedLoop == loop.id ? Color.green.opacity(0.08) : Color.clear)
        }
      }.listStyle(.plain)
    }.padding(14)
  }
  var compactControls: some View {
    VStack(spacing: 8) {
      HStack(spacing: 30) {
        Button {
          model.seek(0)
        } label: {
          Image(systemName: "backward.end.fill")
        }
        .disabled(model.duration == 0)
        Button {
          model.togglePlayback()
        } label: {
          Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
            .font(.title3).frame(width: 48, height: 42)
        }.buttonStyle(.borderedProminent).disabled(model.duration == 0)
        Button {
          model.seek(model.duration)
        } label: {
          Image(systemName: "forward.end.fill")
        }
        .disabled(model.duration == 0)
        Toggle(isOn: Binding(get: { model.repeatTrack }, set: { model.setRepeatTrack($0) })) {
          Image(systemName: "repeat.1")
        }.toggleStyle(.button).disabled(model.duration == 0)
      }
      HStack(spacing: 10) {
        Button {
          adjustSpeed(by: -0.1)
        } label: {
          Image(systemName: "minus")
        }
        .disabled(model.duration == 0)
        Text(String(format: "%.0f%%", model.speed * 100))
          .font(.system(.caption, design: .monospaced)).frame(width: 44)
        Button {
          adjustSpeed(by: 0.1)
        } label: {
          Image(systemName: "plus")
        }
        .disabled(model.duration == 0)
        Button {
          autoSpeedPresented = true
        } label: {
          Image(systemName: "speedometer")
        }
        .buttonStyle(.bordered)
        .tint(model.autoSpeedSettings.isEnabled ? .blue : .primary)
        .disabled(!model.autoSpeedAvailable)
        .help("Auto Speed")
      }
      HStack(spacing: 10) {
        Image(systemName: model.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
          .foregroundStyle(.secondary)
        Slider(value: Binding(get: { model.volume }, set: { model.setVolume($0) }), in: 0...1)
          .disabled(model.duration == 0)
          .accessibilityLabel("Audio volume")
      }.padding(.horizontal, 22)
    }.padding(.vertical, 8)
  }
  var controls: some View {
    HStack(spacing: 16) {
      Button {
        model.seek(0)
      } label: {
        Image(systemName: "backward.end.fill")
      }.help("Go to beginning").disabled(model.duration == 0)
      Button {
        model.togglePlayback()
      } label: {
        Image(systemName: model.isPlaying ? "pause.fill" : "play.fill").font(.title3).frame(
          width: 44, height: 38)
      }.buttonStyle(.borderedProminent).keyboardShortcut(.space, modifiers: [])
      Button {
        model.seek(model.duration)
      } label: {
        Image(systemName: "forward.end.fill")
      }.help("Go to end").disabled(model.duration == 0)
      Toggle(isOn: Binding(get: { model.repeatTrack }, set: { model.setRepeatTrack($0) })) {
        Image(systemName: "repeat.1")
      }.toggleStyle(.button).help("Repeat track")
      Button {
        adjustSpeed(by: -0.1)
      } label: {
        Image(systemName: "minus")
      }.help("Slow down")
      Text(String(format: "%.0f%%", model.speed * 100)).font(.system(.caption, design: .monospaced))
        .frame(width: 42)
      Button {
        adjustSpeed(by: 0.1)
      } label: {
        Image(systemName: "plus")
      }.help("Speed up")
      Button {
        autoSpeedPresented = true
      } label: {
        Label("Auto Speed", systemImage: "speedometer")
      }
      .buttonStyle(.bordered)
      .tint(model.autoSpeedSettings.isEnabled ? .blue : .primary)
      .disabled(!model.autoSpeedAvailable)
      .help(
        model.autoSpeedAvailable
          ? "Configure automatic speed progression"
          : "Enable Repeat Track or select a loop to use Auto Speed")
      Image(systemName: model.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
        .foregroundStyle(.secondary)
      Slider(value: Binding(get: { model.volume }, set: { model.setVolume($0) }), in: 0...1)
        .frame(width: 110)
        .help("Volume: \(Int(model.volume * 100))%")
      Spacer()
    }
  }
  var autoSpeedPanel: some View {
    Form {
      if model.activeLoop == nil {
        Label("Select a loop or enable Repeat Track to use Auto Speed.", systemImage: "info.circle")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      Toggle("Enable automatic speed changes", isOn: autoSpeedBinding(\.isEnabled))
      Picker("Direction", selection: autoSpeedBinding(\.direction)) {
        Text("Increase").tag(AutoSpeedDirection.increase)
        Text("Decrease").tag(AutoSpeedDirection.decrease)
      }
      Stepper(
        "Repeats per change: \(model.autoSpeedSettings.repetitionsPerStep)",
        value: autoSpeedBinding(\.repetitionsPerStep), in: 1...20)
      Stepper(
        "Speed step: \(model.autoSpeedSettings.stepPercent)%",
        value: autoSpeedBinding(\.stepPercent), in: 1...25)
      VStack(alignment: .leading) {
        Text("Minimum speed: \(Int(model.autoSpeedSettings.minimumSpeed * 100))%")
        Slider(
          value: autoSpeedBinding(\.minimumSpeed),
          in: 0.25...max(0.25, model.autoSpeedSettings.maximumSpeed - 0.05), step: 0.05)
      }
      VStack(alignment: .leading) {
        Text("Maximum speed: \(Int(model.autoSpeedSettings.maximumSpeed * 100))%")
        Slider(
          value: autoSpeedBinding(\.maximumSpeed),
          in: min(2, model.autoSpeedSettings.minimumSpeed + 0.05)...2.0, step: 0.05)
      }
      HStack {
        Text("Current speed: \(Int(model.speed * 100))%")
        Spacer()
        Button("Done") { autoSpeedPresented = false }
      }
    }
    .formStyle(.grouped)
  }
  func autoSpeedBinding<Value>(_ keyPath: WritableKeyPath<AutoSpeedSettings, Value>)
    -> Binding<Value>
  {
    Binding(
      get: { model.autoSpeedSettings[keyPath: keyPath] },
      set: { value in
        var settings = model.autoSpeedSettings
        settings[keyPath: keyPath] = value
        model.updateAutoSpeedSettings(settings)
      }
    )
  }
  func adjustSpeed(by amount: Double) {
    let adjusted = min(2, max(0.25, ((model.speed + amount) * 100).rounded() / 100))
    model.setSpeed(adjusted)
  }
  func createSelectedLoop() {
    guard let selection = loopSelection else { return }
    model.createLoop(start: selection.start, end: selection.end)
    loopSelection = nil
    loopSelectionMode = false
  }
  var analysisPanel: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Text("Analysis").font(.headline)
        Spacer()
        Button("Done") { analysisPresented = false }
      }
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Text("EQ").font(.subheadline.weight(.semibold))
          Spacer()
          Button("Reset") {
            model.lowGain = 0
            model.midGain = 0
            model.highGain = 0
            model.setEQ()
          }.font(.caption)
        }
        eqRow(
          "Low",
          value: Binding(
            get: { model.lowGain },
            set: {
              model.lowGain = $0
              model.setEQ()
            }))
        eqRow(
          "Mid",
          value: Binding(
            get: { model.midGain },
            set: {
              model.midGain = $0
              model.setEQ()
            }))
        eqRow(
          "High",
          value: Binding(
            get: { model.highGain },
            set: {
              model.highGain = $0
              model.setEQ()
            }))
      }
      Divider()
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Text("Spettro").font(.subheadline.weight(.semibold))
          Spacer()
          Button {
            model.analyze(at: model.position)
          } label: {
            Image(systemName: "arrow.clockwise")
          }.help("Analizza la posizione corrente")
        }
        Text("Estimate of the notes in the audio").font(.caption).foregroundStyle(.secondary)
        SpectrumView(values: model.spectrum).frame(height: 150)
        PianoKeyboard(spectrum: model.spectrum).frame(height: 78)
        Text(
          "Use this analysis as a listening aid. Harmonics and complex sounds still require listening by ear."
        ).font(.caption2).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
      }
      Spacer()
    }
    .padding(16)
  }
  func eqRow(_ label: String, value: Binding<Double>) -> some View {
    HStack(spacing: 7) {
      Text(label).font(.caption).frame(width: 42, alignment: .leading)
      Slider(value: value, in: -12...12)
      Text(String(format: "%+.0f", value.wrappedValue)).font(.caption.monospacedDigit())
        .foregroundStyle(.secondary).frame(width: 30, alignment: .trailing)
    }
  }
  func time(_ seconds: Double) -> String {
    guard seconds.isFinite else { return "0:00" }
    let s = Int(max(0, seconds))
    return String(format: "%d:%02d", s / 60, s % 60)
  }
}
