import SwiftUI

/// The page for adding a Mac on an iPad: where to get Echo for the Mac, that pairing happens near it, the Macs found
/// on this network each with Pair, and Look Again.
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
  /// The Macs found that this iPad isn't paired with, in the panel's words.
  public var macs: [PanelMac]
  /// "Pair", on each of them.
  public var pair: String
  /// Whether none is found yet while a look is under way.
  public var isLooking: Bool
  /// "Looking for your Macs…".
  public var lookingTitle: String
  /// "Look Again"; nil while a look is under way.
  public var lookAgain: String?

  /// Creates the page.
  public init(
    title: String,
    getEcho: String,
    share: String,
    link: URL?,
    nearby: String,
    macs: [PanelMac],
    pair: String,
    isLooking: Bool,
    lookingTitle: String,
    lookAgain: String?
  ) {
    self.title = title
    self.getEcho = getEcho
    self.share = share
    self.link = link
    self.nearby = nearby
    self.macs = macs
    self.pair = pair
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.lookAgain = lookAgain
  }
}
