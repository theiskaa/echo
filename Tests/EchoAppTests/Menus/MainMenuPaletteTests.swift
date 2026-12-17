import AppKit
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Observation
import Testing

@testable import EchoApp

@MainActor
struct MainMenuPaletteTests {
  // What the menu's own items were asked to do.
  final class Asked {
    var sent: [ViewerEvent] = []
    var sounds = 0
    var settings = 0
    var palettes = 0
  }

  // Whether the keys go to the other Mac, as the menu follows it.
  @Observable
  final class Keys {
    var goToMac = false
  }

  @Test("a palette row runs the main menu's own item for its action, and a row the Mac doesn't list runs nothing")
  func rowsRunTheMenusItems() {
    let asked = Asked()
    let actions = Self.actions(asked)
    let runs: [PaletteAction] = [
      .toggleControl, .fit, .actualSize, .toggleStats, .toggleSound, .settings, .disconnect, .sendFiles, .gestures,
    ]
    for action in runs {
      actions.run(palette: action)
    }
    #expect(asked.sent == [.toggleControl, .scale(.fit), .scale(.actual), .toggleStats, .leave])
    #expect(asked.sounds == 1)
    #expect(asked.settings == 1)
  }

  @Test("View starts with Command Palette…, ⌘K, or ⌃⌘K while the keys go to the Mac, which a hidden twin answers")
  func paletteItem() async throws {
    let asked = Asked()
    let keys = Keys()
    var actions = Self.actions(asked)
    actions.paletteApplies = { true }
    actions.paletteChord = { PaletteShortcut.chord(showsKeys: !keys.goToMac) }
    let menu = MainMenu.make(actions)
    let view = try #require(menu.items.first { $0.title == MenuBarWords.view }?.submenu)
    let item = view.items[0]
    let twin = view.items[1]
    #expect(item.title == MainMenuWords.palette)
    #expect(item.keyEquivalent == "k")
    #expect(item.keyEquivalentModifierMask == .command)
    #expect(twin.isHidden)
    #expect(twin.allowsKeyEquivalentWhenHidden)
    #expect(twin.keyEquivalentModifierMask == [.control, .command])
    #expect(menu.performKeyEquivalent(with: try Self.k([.control, .command])))
    #expect(menu.performKeyEquivalent(with: try Self.k(.command)))
    #expect(asked.palettes == 2)
    keys.goToMac = true
    await eventually { item.keyEquivalentModifierMask == [.control, .command] }
    #expect(item.keyEquivalent == "k")
  }

  // The menu's own items, each telling `asked`.
  private static func actions(_ asked: Asked) -> MainMenuActions {
    MainMenuActions(
      settings: { asked.settings += 1 },
      checkUpdates: {},
      viewer: { nil },
      controlShortcut: { .standard },
      send: { asked.sent.append($0) },
      sound: { asked.sounds += 1 },
      zoom: { _ in },
      sidebarShown: { nil },
      toggleSidebar: {},
      settingsMenu: { nil },
      settingsSend: { _ in },
      showWindow: {},
      macName: { nil },
      macAvailability: { nil },
      run: { _ in },
      spotlight: {},
      leaveTitle: { nil },
      palette: { asked.palettes += 1 }
    )
  }

  // K pressed with `modifiers`.
  private static func k(_ modifiers: NSEvent.ModifierFlags) throws -> NSEvent {
    try #require(
      NSEvent.keyEvent(
        with: .keyDown,
        location: .zero,
        modifierFlags: modifiers,
        timestamp: .zero,
        windowNumber: .zero,
        context: nil,
        characters: modifiers.contains(.control) ? "\u{0B}" : "k",
        charactersIgnoringModifiers: "k",
        isARepeat: false,
        keyCode: KeyCode.k
      )
    )
  }
}
