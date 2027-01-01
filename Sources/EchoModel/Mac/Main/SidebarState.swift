import CoreGraphics
import Foundation

/// What the sidebar draws and how it stands: this Mac, the person's other Macs, "Pair…", the Macs nearby that aren't
/// paired, Finish setting up where the introduction was skipped, and the gear.
public struct SidebarState: Equatable, Sendable {
  /// Beside the card or hidden.
  public var mode: SidebarMode
  /// Whether it shows over the card, as the person asks with the toggle while the card has no room beside it.
  public var overlay: Bool
  /// The band above its first row, which keeps clear of the title bar: the window's title band, or in full screen
  /// over the picture, the title bar macOS slides down there.
  public var topBand: CGFloat
  /// This Mac.
  public var thisMac: ThisMacState
  /// "Your Devices".
  public var macsHeading: String
  /// The other Macs, in the panel's words, but for those in ``nearby``.
  public var macs: [PanelMac]
  /// "Nearby, not paired".
  public var nearbyHeading: String
  /// The Macs found nearby that this one isn't paired with, each with Pair.
  public var nearby: [PanelMac]
  /// The row chosen, whose page the card shows.
  public var selected: SidebarItem?
  /// Whether no Mac is listed yet while a look is under way.
  public var isLooking: Bool
  /// "Looking for your devices…".
  public var lookingTitle: String
  /// "Pair…".
  public var pair: String
  /// "Pair", on each nearby Mac's row.
  public var pairMac: String
  /// "Finish setting up", over the sidebar's foot after Not Now on the welcome; nil otherwise.
  public var finishing: IntroductionLine?
  /// "Settings".
  public var settings: String
  /// A Mac's name and icon while they are being changed, if one is.
  public var editor: MacEditorState?
  /// "Rename", in a row's menu.
  public var rename: String
  /// "Edit Name and Icon…", in a row's menu.
  public var editLook: String
  /// Forget… in the menu of each Mac opened from this device, by its row's id; a row with none here offers none.
  public var forgets: [String: MacForgetState]
  /// The Mac that Return opens, by its row's id, whose menu shows the key; nil while Return does something else.
  public var returnOpens: String?
  /// The toggle's words.
  public var toggle: SidebarToggleState

  /// Creates the state.
  public init(
    mode: SidebarMode,
    overlay: Bool,
    topBand: CGFloat,
    thisMac: ThisMacState,
    macsHeading: String,
    macs: [PanelMac],
    nearbyHeading: String,
    nearby: [PanelMac],
    selected: SidebarItem?,
    isLooking: Bool,
    lookingTitle: String,
    pair: String,
    pairMac: String,
    finishing: IntroductionLine? = nil,
    settings: String,
    editor: MacEditorState?,
    rename: String,
    editLook: String,
    forgets: [String: MacForgetState] = [:],
    returnOpens: String? = nil,
    toggle: SidebarToggleState
  ) {
    self.mode = mode
    self.overlay = overlay
    self.topBand = topBand
    self.thisMac = thisMac
    self.macsHeading = macsHeading
    self.macs = macs
    self.nearbyHeading = nearbyHeading
    self.nearby = nearby
    self.selected = selected
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.pair = pair
    self.pairMac = pairMac
    self.finishing = finishing
    self.settings = settings
    self.editor = editor
    self.rename = rename
    self.editLook = editLook
    self.forgets = forgets
    self.returnOpens = returnOpens
    self.toggle = toggle
  }

  /// Its rows, which the arrows go through, from the top. They end at Pair… while it is chosen, as its page lists the
  /// Macs nearby in their place here.
  package var rows: [SidebarItem] {
    macs.map { .mac($0.id) } + [.add] + nearby.map { .mac($0.id) }
  }

  /// The row chosen, a Mac's by its `choiceID`, as the list tells its rows apart: it changes as another is chosen, not
  /// as the Mac chosen answers at another address.
  package var chosenRow: SidebarItem? {
    guard case .mac(let id) = selected else {
      return selected
    }
    let listed = macs + nearby
    return listed.first { $0.id == id }
      .map { .mac($0.choiceID) }
  }

  /// Whether the person chose another row since: Pair… or from it, as only they do with a Mac paired; else the one
  /// chosen now was listed then, and the one chosen then, if any, still is. A look that loses the Mac chosen, or finds
  /// it again, changes the row by itself.
  ///
  /// - Parameter before: The sidebar as it was.
  /// - Returns: Whether they did.
  package func choseAnother(since before: SidebarState) -> Bool {
    guard chosenRow != before.chosenRow else {
      return false
    }
    if chosenRow == .add || before.chosenRow == .add {
      return true
    }
    return (before.chosenRow == nil || lists(before.chosenRow)) && before.lists(chosenRow)
  }

  // Whether it lists a row, a Mac's by its `choiceID`.
  private func lists(_ row: SidebarItem?) -> Bool {
    let listed = macs + nearby
    return listed.contains { row == .mac($0.choiceID) }
  }

  /// Whether it shows, beside the card or over it.
  package var isShown: Bool {
    overlay || mode == .shown
  }

  /// The sidebar as it stands beside the card: while it shows over the card the editor is that copy's alone, so a Mac's
  /// name and icon are never changed from two places at once.
  public var besideCard: SidebarState {
    var beside = self
    if overlay {
      beside.editor = nil
    }
    return beside
  }
}
