import CoreGraphics

/// The card of the Mac's windows right on the keys row: the windows front to back, each with its app's icon, how they
/// show, and, where the Mac has more than one, its displays. Their pictures come apart from it, as each is ready.
public struct WindowCardState: Equatable, Sendable {
  /// A window on the card.
  public struct Window: Equatable, Sendable, Identifiable {
    /// Its id on the Mac.
    public var id: UInt32
    /// Its title.
    public var title: String
    /// Its app's name.
    public var app: String
    /// Its app's icon; nil until it comes, and where there is none.
    public var icon: CGImage?
    /// Whether it is the one in front there.
    public var isFront: Bool

    /// Creates it.
    public init(id: UInt32, title: String, app: String, icon: CGImage? = nil, isFront: Bool = false) {
      self.id = id
      self.title = title
      self.app = app
      self.icon = icon
      self.isFront = isFront
    }
  }

  /// What stands in the windows' place while none shows.
  public struct Empty: Hashable, Sendable {
    /// "Studio has no windows open."
    public var words: String
    /// Whether it says the Mac answered nothing, so it waits a moment, as the answer may be on its way.
    public var isLate: Bool

    /// Creates it.
    public init(words: String, isLate: Bool = false) {
      self.words = words
      self.isLate = isLate
    }
  }

  /// A choice of how the windows show, in the card's menu.
  public struct Look: Equatable, Sendable, Identifiable {
    /// The look it chooses.
    public var id: WindowCardLook
    /// "Large Pictures".
    public var name: String
    /// Its symbol's name.
    public var symbol: String

    /// Creates it.
    public init(id: WindowCardLook, name: String, symbol: String) {
      self.id = id
      self.name = name
      self.symbol = symbol
    }
  }

  /// "Windows".
  public var title: String
  /// The windows, front to back.
  public var windows: [Window]
  /// What stands in the windows' place while the Mac shows none; nil while there are some or they are on their way.
  public var empty: Empty?
  /// The displays, in the Mac's order; none where it has one.
  public var displays: [DisplayChoice]
  /// The id of the display shown; nil without a choice.
  public var shownDisplay: UInt32?
  /// "How Windows Show", the menu's name.
  public var menu: String
  /// The looks to choose from.
  public var looks: [Look]
  /// The look they show in.
  public var look: WindowCardLook
  /// "Zoom to Window".
  public var zoom: String
  /// Whether the picture zooms to a window as it is tapped.
  public var zooms: Bool
  /// "Close".
  public var close: String

  /// Creates the card.
  public init(
    title: String,
    windows: [Window],
    empty: Empty? = nil,
    displays: [DisplayChoice] = [],
    shownDisplay: UInt32? = nil,
    menu: String,
    looks: [Look],
    look: WindowCardLook = .pictures,
    zoom: String,
    zooms: Bool = true,
    close: String
  ) {
    self.title = title
    self.windows = windows
    self.empty = empty
    self.displays = displays
    self.shownDisplay = shownDisplay
    self.menu = menu
    self.looks = looks
    self.look = look
    self.zoom = zoom
    self.zooms = zooms
    self.close = close
  }
}
