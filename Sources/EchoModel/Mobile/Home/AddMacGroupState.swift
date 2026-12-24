/// Macs found where one look found them, to pair with, under a heading that says where: "On this network" or "On
/// Tailscale". A group shows only with a Mac in it.
public struct AddMacGroupState: Equatable, Identifiable, Sendable {
  /// Where they were found, the heading over them.
  public var title: String
  /// The Macs found there that this device isn't paired with: one it can pair with says so, another says why not.
  public var macs: [PanelMac]

  /// The heading, which no other group on the page has.
  public var id: String { title }

  /// Creates the group.
  public init(title: String, macs: [PanelMac]) {
    self.title = title
    self.macs = macs
  }
}
