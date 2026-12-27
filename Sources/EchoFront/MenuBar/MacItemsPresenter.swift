import EchoModel

/// The menu named for the visited Mac, on a Mac and on iOS alike: Switch Apps, Spotlight and the Mac's commands this
/// device keeps or may keep for itself, each sent with its own keys alone, so every one is a click away in every mode;
/// greyed out under the reason while they can't reach the Mac. Pure.
package enum MacItemsPresenter {
  /// The Mac's commands the menu lists after Switch Apps and Spotlight, in order: Find and ⌘B, which iPadOS may keep,
  /// the window's and the app's own, and the screenshot toolbar, as ⇧⌘5 takes this device's own screenshot here.
  package static let commands: [MacCommand] = [
    .find, .commandB, .closeWindow, .minimize, .hideApp, .quitApp, .screenshotToolbar,
  ]

  // The commands as the menu names them, made once.
  private static let commandItems = commands.map { MacItemsState.Command(command: $0, title: MacMenuWords.command($0)) }

  /// The menu's items.
  ///
  /// - Parameters:
  ///   - name: The Mac's name, the menu's title.
  ///   - symbol: The symbol of the Mac's icon.
  ///   - viewer: The visit as the View menu has it; nil with none to say.
  ///   - recording: Whether Settings records a shortcut, when no key goes anywhere.
  ///   - covered: Whether something covers the picture, as Settings or the list of Macs, when nothing goes to the Mac.
  ///   - reaches: Whether the picture takes input now where the visit would send it: not while another window, as
  ///     Settings on a Mac, is key.
  ///   - holding: Whether a key that went to the Mac is still held, which would change a command's keys there.
  ///   - keysDown: The keys held down on the Mac from here, among them Switch Apps' Tab or Spotlight's Space, which
  ///     would go down twice.
  /// - Returns: The items, which apply only while they reach the Mac, and Switch Apps and Spotlight only while their
  ///   own key isn't held.
  package static func state(
    name: String,
    symbol: String,
    viewer: ViewerMenuState?,
    recording: Bool,
    covered: Bool = false,
    reaches: Bool = true,
    holding: Bool = false,
    keysDown: Set<UInt16> = []
  ) -> MacItemsState {
    let reason = availability(
      viewer: viewer,
      recording: recording,
      covered: covered,
      reaches: reaches,
      holding: holding
    )
    .reason
    return MacItemsState(
      name: name,
      symbol: symbol,
      switchApps: MacMenuWords.switchApps,
      spotlight: MacMenuWords.spotlight,
      commands: commandItems,
      sends: reason == nil,
      switchAppsSends: reason == nil && !keysDown.contains(KeyCode.tab),
      spotlightSends: reason == nil && !keysDown.contains(KeyCode.space),
      reason: reason
    )
  }

  /// Whether the Mac's items reach it now, and why not, without their titles.
  ///
  /// - Parameters:
  ///   - viewer: The visit as the View menu has it; nil with none to say.
  ///   - recording: Whether Settings records a shortcut, when no key goes anywhere.
  ///   - covered: Whether something covers the picture, when nothing goes to the Mac.
  ///   - reaches: Whether the picture takes input now where the visit would send it.
  ///   - holding: Whether a key that went to the Mac is still held.
  /// - Returns: Whether they apply.
  package static func availability(
    viewer: ViewerMenuState?,
    recording: Bool,
    covered: Bool = false,
    reaches: Bool = true,
    holding: Bool = false
  ) -> MacItemsAvailability {
    let away = covered || (viewer?.sends == true && !reaches)
    return MacItemsAvailability(reason: reason(viewer, recording: recording, covered: away, holding: holding))
  }

  /// Why the Mac's items don't apply now.
  ///
  /// - Parameters:
  ///   - viewer: The visit as the View menu has it; nil with none to say.
  ///   - recording: Whether Settings records a shortcut.
  ///   - covered: Whether something covers the picture.
  ///   - holding: Whether a key that went to the Mac is still held.
  /// - Returns: The reason; nil while they reach the Mac.
  package static func reason(
    _ viewer: ViewerMenuState?,
    recording: Bool,
    covered: Bool = false,
    holding: Bool = false
  ) -> String? {
    if recording {
      return MacMenuWords.recording
    }
    if covered {
      return MacMenuWords.covered
    }
    guard let viewer, !viewer.sends else {
      if viewer == nil {
        return MacMenuWords.watching
      }
      return holding ? MacMenuWords.holding : nil
    }
    if viewer.controlling || !viewer.connected {
      return MacMenuWords.paused
    }
    return switch viewer.leave {
    case .watchOnly: MacMenuWords.watchOnly
    case .needsAccessibility: MacMenuWords.needsAccessibility
    case .allowed: viewer.canControl ? MacMenuWords.watching : MacMenuWords.paused
    }
  }
}
