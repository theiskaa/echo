/// A Mac with its own way of pointing, in a row of its own on Settings › Touch, which the choice over it doesn't
/// change: its name and its way, and a tap that opens its page, where the way is set; or, for the Mac open now, whose
/// page the visit takes, the page's menu itself.
public struct MacPointingState: Equatable, Sendable, Identifiable {
  /// What stays the same as a look finds it at another address, which its menu's choice is kept by.
  public var id: String
  /// Its row's id on the home, which opens its page.
  public var page: String
  /// Its name.
  public var name: String
  /// "Trackpad" or "Touch".
  public var way: String
  /// The menu its page has, titled with its name; nil for a Mac whose page opens.
  public var menu: MenuRowState?

  /// Creates the row.
  public init(id: String, page: String, name: String, way: String, menu: MenuRowState? = nil) {
    self.id = id
    self.page = page
    self.name = name
    self.way = way
    self.menu = menu
  }
}
