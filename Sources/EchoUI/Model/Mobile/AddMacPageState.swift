import SwiftUI

/// The page for adding a Mac on iOS: where to get Echo for the Mac, with Share, the field for this device's name until
/// it first pairs, and three sections. The first scans the code a Mac shows, where the device can scan. The second
/// holds the Macs found on this network, each with Pair, or in their place that a look is under way, where to turn
/// Local Network on when a look found none, or that the ones it found are already paired; its title ends in Look
/// Again. The third holds the field for a Mac's Tailscale name or address, with Pair.
public struct AddMacPageState: Equatable, Sendable {
  /// "Add a Mac".
  public var title: String
  /// That Echo must be open on the Mac too, and where to get it.
  public var getEcho: String
  /// "Share", which shares ``link``.
  public var share: String
  /// Where Echo for the Mac is downloaded; nil shows no Share.
  public var link: URL?
  /// That pairing happens near the Mac, where someone clicks Allow, under the Macs found.
  public var nearby: String
  /// The field for this device's name, above the Macs found, until it first pairs; nil once it has.
  public var naming: NameFieldState?
  /// The section that scans a Mac's code, first on the page; nil where the device can't scan.
  public var scan: ScanSectionState?
  /// "On this network", the title over the Macs found.
  public var network: String
  /// The Macs found that this device isn't paired with, in the panel's words.
  public var macs: [PanelMac]
  /// "Pair", on each of them.
  public var pair: String
  /// Whether none is found yet while a look is under way.
  public var isLooking: Bool
  /// "Looking for your Macs…".
  public var lookingTitle: String
  /// Where to turn Local Network on, when a look found no Mac on this network; nil hides it with Open Settings.
  public var localNetwork: String?
  /// "Open Settings", under ``localNetwork``.
  public var openSettings: String
  /// That a look found only Macs already paired, and where they are listed; nil when it found one to pair, or none.
  public var noNew: String?
  /// "Over Tailscale", the last section's title.
  public var tailscale: String
  /// What to type in the field for a Mac's Tailscale name or address, under the last section.
  public var typedHint: String
  /// "Name or address", shown in that field while nothing is typed.
  public var typedPlaceholder: String
  /// What is typed in it.
  public var typed: String
  /// Whether what is typed is a name or an address, so its Pair can be pressed.
  public var canPairTyped: Bool
  /// "Look Again", at the end of the title over the Macs found; nil while a look is under way.
  public var lookAgain: String?

  /// Creates the page.
  public init(
    title: String,
    getEcho: String,
    share: String,
    link: URL?,
    nearby: String,
    naming: NameFieldState?,
    scan: ScanSectionState?,
    network: String,
    macs: [PanelMac],
    pair: String,
    isLooking: Bool,
    lookingTitle: String,
    localNetwork: String?,
    openSettings: String,
    noNew: String?,
    tailscale: String,
    typedHint: String,
    typedPlaceholder: String,
    typed: String,
    canPairTyped: Bool,
    lookAgain: String?
  ) {
    self.title = title
    self.getEcho = getEcho
    self.share = share
    self.link = link
    self.nearby = nearby
    self.naming = naming
    self.scan = scan
    self.network = network
    self.macs = macs
    self.pair = pair
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.localNetwork = localNetwork
    self.openSettings = openSettings
    self.noNew = noNew
    self.tailscale = tailscale
    self.typedHint = typedHint
    self.typedPlaceholder = typedPlaceholder
    self.typed = typed
    self.canPairTyped = canPairTyped
    self.lookAgain = lookAgain
  }
}
