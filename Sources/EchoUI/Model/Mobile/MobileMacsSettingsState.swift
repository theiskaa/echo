/// Macs in Settings on iOS: the paired Macs, each opening a page of its own with its name and icon, its address and
/// Forget, which asks first; and Add a Mac at their foot.
public struct MobileMacsSettingsState: Equatable, Sendable {
  /// The paired Macs, each with its address; what the list says without any; and, under it, why the last Forget
  /// failed.
  public var list: MacListState
  /// "Add a Mac…", under them.
  public var add: String
  /// "Address", on a Mac's page, before where it is reached.
  public var address: String
  /// "Forget This Mac", on a Mac's page.
  public var forgetMac: String
  /// "Forget", in the question it asks first.
  public var forget: String

  /// Creates the page.
  public init(list: MacListState, add: String, address: String, forgetMac: String, forget: String) {
    self.list = list
    self.add = add
    self.address = address
    self.forgetMac = forgetMac
    self.forget = forget
  }

  /// A paired Mac, by its row's id.
  ///
  /// - Parameter id: The id.
  /// - Returns: The Mac, while it is paired.
  public func mac(_ id: String) -> RememberedMac? {
    list.macs.first { $0.id == id }
  }
}
