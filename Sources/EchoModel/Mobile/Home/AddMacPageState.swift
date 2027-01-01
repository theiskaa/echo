import CoreGraphics
import Foundation

/// The page for adding a Mac on iOS, down one column from one leading edge: its title; that Local Network is off for
/// Echo, when a look found it so; the Macs found, each with Pair, under "Nearby", or that none is found yet and what to
/// do on the Mac; under "Its Tailscale name" the field for it and, where the device can scan, the way to scan a Mac's
/// code; and under "Before you pair" what Macs will see this device as, until it first pairs, and where to get Echo for
/// the Mac.
public struct AddMacPageState: Equatable, Sendable {
  /// "Add a Device".
  public var title: String
  /// How the page offers to scan a Mac's code, under the field; nil where the device can't scan.
  public var scan: AddMacScanState?
  /// What Macs will see this device as, until it first pairs; nil once it has.
  public var seenAs: SeenAsState?
  /// "Nearby", over the Macs found.
  public var nearby: String
  /// The Macs found that this device isn't paired with: one it can pair with says so and where it was found, another
  /// says why not.
  public var macs: [PanelMac]
  /// What stands in their place while none is found; nil while one is, or while Echo can't look.
  public var none: AddMacNoneState?
  /// "Pair", on each of them and at the end of the Tailscale field.
  public var pair: String
  /// That Local Network is off for Echo; nil while it isn't.
  public var localNetwork: LocalNetworkNoteState?
  /// "Its Tailscale name", over the field and what VoiceOver calls it.
  public var tailscale: String
  /// "my-macbook-pro", in the field while nothing is typed.
  public var tailscaleExample: String
  /// What is typed in it.
  public var typed: String
  /// Whether what is typed is a name or an address, so Pair shows at the field's end.
  public var canPairTyped: Bool
  /// "Type a name like my-macbook-pro or an address like 100.64.0.7.", under the field where it is needed.
  public var typeHelp: String
  /// Whether what is typed can't be a name or an address, nor go on to be one, so the page says what to type.
  public var needsTypeHelp: Bool
  /// "Before you pair", over this device's name and where to get Echo.
  public var before: String
  /// "Get Echo for a device", the row that shares ``link``.
  public var getEcho: String
  /// "echotail.net", at that row's end: where ``link`` leads.
  public var site: String
  /// "Share", what VoiceOver reads at that row's end.
  public var share: String
  /// Where Echo for the Mac is downloaded; nil shows no such row.
  public var link: URL?

  /// Creates the page.
  public init(
    title: String,
    scan: AddMacScanState?,
    seenAs: SeenAsState?,
    nearby: String,
    macs: [PanelMac],
    none: AddMacNoneState? = nil,
    pair: String,
    localNetwork: LocalNetworkNoteState?,
    tailscale: String,
    tailscaleExample: String,
    typed: String,
    canPairTyped: Bool,
    typeHelp: String,
    needsTypeHelp: Bool = false,
    before: String,
    getEcho: String,
    site: String,
    share: String,
    link: URL?
  ) {
    self.title = title
    self.scan = scan
    self.seenAs = seenAs
    self.nearby = nearby
    self.macs = macs
    self.none = none
    self.pair = pair
    self.localNetwork = localNetwork
    self.tailscale = tailscale
    self.tailscaleExample = tailscaleExample
    self.typed = typed
    self.canPairTyped = canPairTyped
    self.typeHelp = typeHelp
    self.needsTypeHelp = needsTypeHelp
    self.before = before
    self.getEcho = getEcho
    self.site = site
    self.share = share
    self.link = link
  }
}
