import CoreGraphics
import Foundation

/// What the home on iOS says while this device knows no Mac and no look is under way: what to do on the Mac, in three
/// short steps, the other ways to add a Mac, that Local Network is off for Echo while it is, and why the camera can't
/// scan where it can't. The one thing to do here is the button at the list's foot (``HomeState/add``), unless a Mac
/// found nearby is (``HomeMacState/isPrimary``). Where the window has room for the list and the page, the page says all
/// this and the list what it will hold.
public struct HomeEmptyState: Equatable, Sendable {
  /// "Add your first device".
  public var title: String
  /// "Pair once, then see and use it from this iPhone."
  public var detail: String
  /// "Not here?", over the steps where they follow the Macs found nearby; nil while none is found.
  public var stepsHeading: String?
  /// Where Echo for the Mac is, which the first step's button shares; nil leaves the button out.
  public var link: URL?
  /// "Share", which VoiceOver reads for that button.
  public var share: String
  /// What to do on the Mac, a step each, getting Echo there first, with the names of what to choose there in bold.
  public var steps: [AttributedString]
  /// The page for adding a Mac, under that button where the device can scan; nil where it already
  /// opens it.
  public var other: HomeAction?
  /// That Local Network is off for Echo, under the steps; nil while it isn't.
  public var localNetwork: LocalNetworkNoteState?
  /// Why Echo can't use the camera, under the steps; nil while it can, hasn't asked yet, or the device has none.
  public var note: String?
  /// "Open Settings", under ``note``; nil where the person can't turn the camera on for Echo.
  public var openSettings: String?
  /// "Your devices show here once you pair one.", all the list says while the page beside it says the rest.
  public var waits: String

  /// Creates the words.
  public init(
    title: String,
    detail: String,
    stepsHeading: String? = nil,
    link: URL? = nil,
    share: String,
    steps: [AttributedString],
    other: HomeAction?,
    localNetwork: LocalNetworkNoteState? = nil,
    note: String? = nil,
    openSettings: String? = nil,
    waits: String
  ) {
    self.title = title
    self.detail = detail
    self.stepsHeading = stepsHeading
    self.link = link
    self.share = share
    self.steps = steps
    self.other = other
    self.localNetwork = localNetwork
    self.note = note
    self.openSettings = openSettings
    self.waits = waits
  }
}
