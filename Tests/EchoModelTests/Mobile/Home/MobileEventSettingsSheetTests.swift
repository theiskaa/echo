import Testing

@testable import EchoModel

struct MobileEventSettingsSheetTests {
  @Test("everything done in Settings on iOS reaches the window as what it does there")
  func mapsEachEvent() {
    let pairs: [(SettingsSheetEvent, MobileEvent)] = [
      (.close, .closeSettings),
      (.path([.section(.keyboard), .customizeKeys]), .settingsPath([.section(.keyboard), .customizeKeys])),
      (.deviceName, .deviceName),
      (.settings(.recordShortcut), .settings(.recordShortcut)),
      (.remaps(true), .remaps(true)),
      (.showKeys(2), .showKeys(2)),
      (.haptics(true), .haptics(true)),
      (.zoomToType(true), .zoomToType(true)),
      (.lineTyping(true), .lineTyping(true)),
      (.talkSize(3), .talkSize(3)),
      (.talkLanguage(1), .talkLanguage(1)),
      (.keyEditor(.remove(.escape)), .keyEditor(.remove(.escape))),
      (.shortcutEditor(.save), .shortcutEditor(.save)),
      (.periodEscapes(true), .periodEscapes(true)),
      (.swipeKey(1), .swipeKey(1)),
      (.pointing(1), .pointing(1)),
      (.trackingSpeed(3), .trackingSpeed(3)),
      (.leftHanded(true), .leftHanded(true)),
      (.dragging(1), .dragging(1)),
      (.sentFiles(1), .sentFiles(1)),
      (.showLesson, .showLesson),
    ]
    for (sheet, window) in pairs {
      #expect(MobileEvent(sheet) == window)
    }
  }
}
