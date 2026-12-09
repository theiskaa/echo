import EchoUI

/// What the system's sidebar button, or the system laying the two out, last made of the list of Macs and the page
/// while the window has room for both, with whether a visit's picture had the window then. A visit's picture has the
/// whole window, so the list is away while it does and beside the page while none does; what was made holds until a
/// picture takes the window or leaves it: the list brought back over a visit stays while that visit has the window,
/// and the list put away beside a page stays away while no visit has it.
nonisolated struct MobileColumnsChoice: Equatable {
  /// What was made of the two.
  var made = MobileColumns.both
  /// Whether a visit's picture had the window when it was made.
  var onStage = false

  /// What shows of the two.
  ///
  /// - Parameter onStage: Whether a visit's picture has the window now.
  /// - Returns: The list and the page, or the page alone.
  func columns(onStage: Bool) -> MobileColumns {
    if self.onStage == onStage {
      return made
    }
    return onStage ? .page : .both
  }
}
