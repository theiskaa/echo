/// A permission still to allow, at Setup's top: what it is for, and the buttons that move it on.
public struct SetupStepState: Equatable, Sendable, Identifiable {
  /// The permission's identity.
  public var id: String
  /// Its symbol.
  public var symbol: String
  /// "Allow Accessibility".
  public var title: String
  /// What it is for, or what to do once it was asked for and is still off.
  public var detail: String
  /// Its buttons beside the main one, or all of them where another step comes first.
  public var others: [RowAction]
  /// The one thing to do now, which Return does too; nil where another step comes first.
  public var main: RowAction?
  /// "Reopening…", in place of the buttons, while Echo opens again; nil otherwise.
  public var progress: String?

  /// Creates the step.
  public init(
    id: String,
    symbol: String,
    title: String,
    detail: String,
    others: [RowAction] = [],
    main: RowAction? = nil,
    progress: String? = nil
  ) {
    self.id = id
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.others = others
    self.main = main
    self.progress = progress
  }
}
