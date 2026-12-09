import SwiftUI

/// The page for adding a Mac on an iPad: where to get Echo for the Mac, that pairing happens near it, the field for
/// this iPad's name until it first pairs, the Macs found on this network each with Pair, where to turn Local Network on
/// when none is found, the field for a Mac's Tailscale name or address with Pair, and Look Again.
public struct AddMacPageState: Equatable, Sendable {
  /// "Add a Mac".
  public var title: String
  /// That Echo must be open on the Mac too, and where to get it.
  public var getEcho: String
  /// "Share", which shares ``link``.
  public var share: String
  /// Where Echo for the Mac is downloaded; nil shows no Share.
  public var link: URL?
  /// That pairing happens near the Mac, where someone clicks Allow.
  public var nearby: String
  /// The field for this iPad's name, above the Macs found, until it first pairs; nil once it has.
  public var naming: NameFieldState?
  /// The Macs found that this iPad isn't paired with, in the panel's words.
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
  /// What to type in the field for a Mac's Tailscale name or address, above it.
  public var typedHint: String
  /// "Name or address", shown in that field while nothing is typed.
  public var typedPlaceholder: String
  /// What is typed in it.
  public var typed: String
  /// Whether what is typed is a name or an address, so its Pair can be pressed.
  public var canPairTyped: Bool
  /// "Look Again"; nil while a look is under way.
  public var lookAgain: String?

  /// Creates the page.
  public init(
    title: String,
    getEcho: String,
    share: String,
    link: URL?,
    nearby: String,
    naming: NameFieldState?,
    macs: [PanelMac],
    pair: String,
    isLooking: Bool,
    lookingTitle: String,
    localNetwork: String?,
    openSettings: String,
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
    self.macs = macs
    self.pair = pair
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.localNetwork = localNetwork
    self.openSettings = openSettings
    self.typedHint = typedHint
    self.typedPlaceholder = typedPlaceholder
    self.typed = typed
    self.canPairTyped = canPairTyped
    self.lookAgain = lookAgain
  }
}
