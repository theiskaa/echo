/// The two rows at the foot of a paired Mac's page on iOS: Rename, which opens the editor of its name and icon, and
/// Forget This Device, which asks first; and, under them, why the Mac couldn't be forgotten, should Forget have failed.
public struct MacLinksState: Equatable, Sendable {
  /// "Rename".
  public var rename: String
  /// Forget This Device, with what it asks.
  public var forget: MacForgetState
  /// Why the last Forget of this Mac failed, as a sentence; nil where none did.
  public var failure: String?

  /// Creates the rows.
  public init(rename: String, forget: MacForgetState, failure: String? = nil) {
    self.rename = rename
    self.forget = forget
    self.failure = failure
  }
}
