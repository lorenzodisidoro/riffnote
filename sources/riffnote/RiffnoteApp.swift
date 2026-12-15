import SwiftUI

@main
struct RiffnoteApp: App {
  @StateObject private var model = AudioModel()
  var body: some Scene {
    WindowGroup {
      ContentView().environmentObject(model).frame(minWidth: 920, minHeight: 650)
    }
    .commands {
      CommandGroup(replacing: .newItem) {}
      CommandMenu("Playback") {
        Button("Open Audio…") { model.openFile() }.keyboardShortcut("o", modifiers: .command)
        Button(model.isPlaying ? "Pause" : "Play") { model.togglePlayback() }.keyboardShortcut(
          .space, modifiers: [])
        Button("Add Marker") { model.addMarker() }.keyboardShortcut("m", modifiers: [])
      }
    }
  }
}
