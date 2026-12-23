import CoreGraphics
import Foundation

/// What the sidebar draws and how it stands: this Mac, the person's other Macs under a title with a plus, the Macs
/// nearby that aren't paired, Finish setting up where the introduction was skipped, and the gear.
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
  /// "Your Macs".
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
  /// "Looking for your Macs…".
  public var lookingTitle: String
  /// "None yet", while no Mac is listed and no look is under way; nil otherwise.
  public var noneYet: String?
  /// "Pair a Device", what the plus beside the title is for.
  public var pair: String
  /// Whether the plus can be pressed: not while a Mac that let this one in has the card.
  public var canPair: Bool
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
    noneYet: String? = nil,
    pair: String,
    canPair: Bool = true,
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
    self.noneYet = noneYet
    self.pair = pair
    self.canPair = canPair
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

  /// Its Macs' rows, which the arrows go through, from the top.
  package var rows: [SidebarItem] {
    let listed = macs + nearby
    return listed.map { .mac($0.id) }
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
