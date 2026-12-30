import EchoModel

/// The actions run lately from the command palette, as this device keeps them: the latest first, at most ``most``,
/// each once. A display's row, what a Mac names and Disconnect are never kept: the first two are one Mac's own, and
/// Return on a palette just opened must never end a visit. Nor is Look Again, which is greyed while a look runs: kept,
/// it would come back to the top as the look ends, and Return would run it in place of the row that was lit. Kept as
/// words, so a list from another version reads what it can. Pure.
package enum PaletteRecents {
  /// The most kept, and shown.
  package static let most = 3
  /// The most apps kept as opened lately on a Mac, and menu commands run in a visit. Not measured: as many as a kind
  /// lists while searching (``PalettePresenter/mostOfEach``), so all of them can still stand there.
  package static let mostOnMac = 8

  /// The list after an action ran.
  ///
  /// - Parameters:
  ///   - action: The action run.
  ///   - recents: The list before, latest first.
  /// - Returns: The list with it first, once, at most ``most``; unchanged for an action never kept.
  package static func noting(_ action: PaletteAction, in recents: [PaletteAction]) -> [PaletteAction] {
    guard word(action) != nil else {
      return recents
    }
    return first(action, of: most, in: recents)
  }

  /// The apps opened on a Mac, or the menu commands run there, after one more was.
  ///
  /// - Parameters:
  ///   - thing: The app's name, or the command.
  ///   - lately: The list before, latest first.
  /// - Returns: The list with it first, once, at most ``mostOnMac``.
  package static func noting<Thing: Equatable>(onMac thing: Thing, in lately: [Thing]) -> [Thing] {
    first(thing, of: mostOnMac, in: lately)
  }

  /// The list as it is kept.
  ///
  /// - Parameter recents: The list, latest first.
  /// - Returns: Its words.
  package static func kept(_ recents: [PaletteAction]) -> [String] {
    recents.compactMap { word($0)?.rawValue }
  }

  /// The list as it was kept, words it doesn't know left out.
  ///
  /// - Parameter kept: Its words.
  /// - Returns: The list, latest first, at most ``most``.
  package static func read(_ kept: [String]) -> [PaletteAction] {
    let read = kept.compactMap { Word(rawValue: $0)?.action }
    return Array(read.prefix(most))
  }

  private static func first<Thing: Equatable>(_ thing: Thing, of most: Int, in list: [Thing]) -> [Thing] {
    let noted = [thing] + list.filter { $0 != thing }
    return Array(noted.prefix(most))
  }

  // An action's word; nil for one never kept.
  private static func word(_ action: PaletteAction) -> Word? {
    switch action {
    case .sendFiles: .sendFiles
    case .sendPhotos: .sendPhotos
    case .bringCopied: .bringCopied
    case .toggleControl: .toggleControl
    case .lastWindow: .lastWindow
    case .fit: .fit
    case .actualSize: .actualSize
    case .fullScreen: .fullScreen
    case .toggleSound: .toggleSound
    case .toggleStats: .toggleStats
    case .toggleKeys: .toggleKeys
    case .toggleKeyboard: .toggleKeyboard
    case .talk: .talk
    case .customizeKeys: .customizeKeys
    case .switchPointing: .switchPointing
    case .gestures: .gestures
    case .settings: .settings
    case .addMac: .addMac
    case .openAnotherMac: .openAnotherMac
    case .showDisplay, .lookAgain, .disconnect, .mac: nil
    }
  }

  /// The word each action is kept as, which people's devices hold: none is ever renamed.
  enum Word: String, CaseIterable {
    case sendFiles
    case sendPhotos
    case bringCopied
    case toggleControl
    case lastWindow
    case fit
    case actualSize
    case fullScreen
    case toggleSound
    case toggleStats
    case toggleKeys
    case toggleKeyboard
    case talk
    case customizeKeys
    case switchPointing
    case gestures
    case settings
    case addMac
    case openAnotherMac

    /// The action it is read back as.
    var action: PaletteAction {
      switch self {
      case .sendFiles: .sendFiles
      case .sendPhotos: .sendPhotos
      case .bringCopied: .bringCopied
      case .toggleControl: .toggleControl
      case .lastWindow: .lastWindow
      case .fit: .fit
      case .actualSize: .actualSize
      case .fullScreen: .fullScreen
      case .toggleSound: .toggleSound
      case .toggleStats: .toggleStats
      case .toggleKeys: .toggleKeys
      case .toggleKeyboard: .toggleKeyboard
      case .talk: .talk
      case .customizeKeys: .customizeKeys
      case .switchPointing: .switchPointing
      case .gestures: .gestures
      case .settings: .settings
      case .addMac: .addMac
      case .openAnotherMac: .openAnotherMac
      }
    }
  }
}
