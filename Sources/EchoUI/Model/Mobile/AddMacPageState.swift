import SwiftUI

/// The page for adding a Mac on iOS, down one column: Echo's icon and the title, then, where the device can scan, what
/// to do on the Mac and Scan Code; until this device first pairs, what the Mac will see it as; the Macs found on this
/// network, each with Pair, or that a look is under way, or where to turn Local Network on when a look found none, a
/// section that shows only with one of those; the field for a Mac's Tailscale name; and at the foot where to get Echo
/// for the Mac, with Share.
public struct AddMacPageState: Equatable, Sendable {
  /// "Add a Mac".
  public var title: String
  /// What to do on the Mac and Scan Code, under the title; nil where the device can't scan.
  public var scan: AddMacScanState?
  /// What the Mac will see this device as, with Change, until it first pairs; nil once it has.
  public var seenAs: SeenAsState?
  /// "Nearby on this network", the title over the Macs found; nil while the section has nothing to show.
  public var network: String?
  /// The Macs found that this device isn't paired with, in the panel's words.
  public var macs: [PanelMac]
  /// "Pair", on each of them and at the end of the Tailscale field.
  public var pair: String
  /// "Looking for your Macs…", while none is found yet and a look is under way.
  public var looking: String?
  /// Where to turn Local Network on, when a look found no Mac on this network; nil hides it with Open Settings.
  public var localNetwork: String?
  /// "Open Settings", under ``localNetwork``.
  public var openSettings: String
  /// "Or type its Tailscale name", the title over the field.
  public var tailscale: String
  /// "studio.example.ts.net", shown in the field while nothing is typed.
  public var typedPlaceholder: String
  /// What is typed in it.
  public var typed: String
  /// Whether what is typed is a name or an address, so Pair shows at the field's end.
  public var canPairTyped: Bool
  /// "No Echo on your Mac yet? Get it at echotail.net.", at the page's foot.
  public var getEcho: String
  /// "Share", which shares ``link``.
  public var share: String
  /// Where Echo for the Mac is downloaded; nil shows no Share.
  public var link: URL?

  /// Creates the page.
  public init(
    title: String,
    scan: AddMacScanState?,
    seenAs: SeenAsState?,
    network: String?,
    macs: [PanelMac],
    pair: String,
    looking: String?,
    localNetwork: String?,
    openSettings: String,
    tailscale: String,
    typedPlaceholder: String,
    typed: String,
    canPairTyped: Bool,
    getEcho: String,
    share: String,
    link: URL?
  ) {
    self.title = title
    self.scan = scan
    self.seenAs = seenAs
    self.network = network
    self.macs = macs
    self.pair = pair
    self.looking = looking
    self.localNetwork = localNetwork
    self.openSettings = openSettings
    self.tailscale = tailscale
    self.typedPlaceholder = typedPlaceholder
    self.typed = typed
    self.canPairTyped = canPairTyped
    self.getEcho = getEcho
    self.share = share
    self.link = link
  }
}
