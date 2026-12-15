import AVFoundation

extension AudioModel {
  /// Track settings, markers, loops, and their per-file persistence.
  func setVolume(_ value: Double) {
    volume = min(max(value, 0), 1)
    player.volume = Float(volume)
  }
  func updateAutoSpeedSettings(_ settings: AutoSpeedSettings) {
    let wasEnabled = autoSpeedSettings.isEnabled
    autoSpeedSettings = settings
    loopSpeedProgression.reset()
    if settings.isEnabled, activeLoop != nil {
      setSpeed(
        min(
          max(speed, min(settings.minimumSpeed, settings.maximumSpeed)),
          max(settings.minimumSpeed, settings.maximumSpeed)))
    } else if wasEnabled && !settings.isEnabled {
      setSpeed(1)
    }
    save()
  }
  func setRepeatTrack(_ enabled: Bool) {
    repeatTrack = enabled
    loopSpeedProgression.reset()
    disableAutoSpeedIfUnavailable()
  }
  func setPitch(_ value: Double) {
    pitch = value
    timePitch.pitch = Float(value * 100)
  }
  func setEQ() {
    eq.bands[0].gain = Float(lowGain)
    eq.bands[1].gain = Float(midGain)
    eq.bands[2].gain = Float(highGain)
  }
  func addMarker() {
    markers.append(Marker(time: position, label: "Marker \(markers.count + 1)"))
    save()
  }
  func rename(_ marker: Marker, to name: String) {
    guard let i = markers.firstIndex(where: { $0.id == marker.id }) else { return }
    markers[i].label = name
    save()
  }
  func delete(_ marker: Marker) {
    markers.removeAll { $0.id == marker.id }
    save()
  }
  func createLoop() {
    let start = max(0, position - 2)
    let end = min(duration, position + 2)
    createLoop(start: start, end: end)
  }
  func createLoop(start: Double, end: Double) {
    let lower = min(max(0, start), duration)
    let upper = min(max(lower + 0.1, end), duration)
    guard upper > lower else { return }
    let loop = LoopPoint(name: "Loop \(loops.count + 1)", start: lower, end: upper)
    loops.append(loop)
    selectedLoop = loop.id
    loopSpeedProgression.reset()
    constrainSpeedToAutoLimits()
    seek(lower)
    save()
  }
  func selectLoop(_ loop: LoopPoint) {
    selectedLoop = loop.id
    loopSpeedProgression.reset()
    constrainSpeedToAutoLimits()
    seek(loop.start)
    save()
  }
  func updateLoopName(_ loop: LoopPoint, _ name: String) {
    guard let i = loops.firstIndex(where: { $0.id == loop.id }) else { return }
    loops[i].name = name
    save()
  }
  func removeLoop(_ loop: LoopPoint) {
    loops.removeAll { $0.id == loop.id }
    if selectedLoop == loop.id {
      selectedLoop = nil
      loopSpeedProgression.reset()
    }
    disableAutoSpeedIfUnavailable()
    save()
  }
  func jumpMarker(_ marker: Marker) { seek(marker.time) }
  func save() {
    guard let bookmarkURL,
      let data = try? JSONEncoder().encode(
        SessionData(
          markers: markers, loops: loops, autoSpeedSettings: autoSpeedSettings, bpm: bpm,
          bpmIsManual: bpmIsManual, metronomeEnabled: metronomeEnabled,
          metronomeVolume: metronomeVolume))
    else { return }
    try? data.write(to: bookmarkURL, options: .atomic)
  }
  private func constrainSpeedToAutoLimits() {
    guard autoSpeedSettings.isEnabled else { return }
    setSpeed(
      min(
        max(speed, min(autoSpeedSettings.minimumSpeed, autoSpeedSettings.maximumSpeed)),
        max(autoSpeedSettings.minimumSpeed, autoSpeedSettings.maximumSpeed)))
  }
  var autoSpeedAvailable: Bool { repeatTrack || activeLoop != nil }
  func disableAutoSpeedIfUnavailable() {
    guard !autoSpeedAvailable, autoSpeedSettings.isEnabled else { return }
    var settings = autoSpeedSettings
    settings.isEnabled = false
    updateAutoSpeedSettings(settings)
  }
}
