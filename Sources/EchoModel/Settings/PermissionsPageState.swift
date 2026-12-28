/// Permissions: what Echo needs from macOS, each with where it stands, and how one is turned on.
public struct PermissionsPageState: Equatable, Sendable {
  /// "What Echo Needs from macOS", over them.
  public var title: String
  /// The permissions.
  public var permissions: [PermissionRowState]
  /// That Echo couldn't reopen, which a permission's Reopen asks for, under them; nil while nothing went wrong.
  public var problem: WarningRowState?
  /// "How to Turn One On", over the steps.
  public var stepsTitle: String
  /// What to do, in order, each true of either permission; none while no permission offers Allow….
  public var steps: [String]
  /// Under the steps: that Echo shows each as the person goes.
  public var stepsNote: String

  /// Creates the page.
  public init(
    title: String,
    permissions: [PermissionRowState],
    problem: WarningRowState? = nil,
    stepsTitle: String,
    steps: [String],
    stepsNote: String
  ) {
    self.title = title
    self.permissions = permissions
    self.problem = problem
    self.stepsTitle = stepsTitle
    self.steps = steps
    self.stepsNote = stepsNote
  }
}
