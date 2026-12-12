import SwiftUI

/// What the home on iOS says while this device knows no Mac and no look is under way: what to do on the Mac, in two
/// short steps, and the one thing to do here, with why the camera can't scan where it can't.
public struct HomeEmptyState: Equatable, Sendable {
  /// "Add your first Mac".
  public var title: String
  /// "Pair once, then see and use it from this iPhone."
  public var detail: String
  /// What to do on the Mac, a step each, with the names of what to choose there in bold.
  public var steps: [AttributedString]
  /// The one thing to do here: Scan Code where the device can scan, Add a Mac where it can't.
  public var action: HomeEmptyAction
  /// The page for adding a Mac, beside Scan Code; nil where the action already opens it.
  public var other: HomeEmptyAction?
  /// Why Echo can't use the camera, over the action; nil while it can, hasn't asked yet, or the device has none.
  public var note: String?
  /// "Open Settings", under ``note``; nil where the person can't turn the camera on for Echo.
  public var openSettings: String?

  /// Creates the words.
  public init(
    title: String,
    detail: String,
    steps: [AttributedString],
    action: HomeEmptyAction,
    other: HomeEmptyAction?,
    note: String? = nil,
    openSettings: String? = nil
  ) {
    self.title = title
    self.detail = detail
    self.steps = steps
    self.action = action
    self.other = other
    self.note = note
    self.openSettings = openSettings
  }
}
