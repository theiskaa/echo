#if os(iOS)
  import UIKit

  extension StageInput {
    /// Keys went down in a view taking the keys, which hands them here: the presses that go on to the system, which
    /// the view passes to its own super. Any view may take the keys and hand them on so.
    ///
    /// - Parameter presses: The presses.
    /// - Returns: Those that go on to the system.
    func began(_ presses: Set<UIPress>) -> Set<UIPress> {
      presses.filter { press in
        KeyPress(press)
          .map { began($0) } ?? true
      }
    }

    /// Keys came up in a view taking the keys, or their presses were cancelled: the presses that go on to the system.
    ///
    /// - Parameter presses: The presses.
    /// - Returns: Those that go on to the system.
    func ended(_ presses: Set<UIPress>) -> Set<UIPress> {
      presses.filter { press in
        KeyPress(press)
          .map { ended($0) } ?? true
      }
    }
  }
#endif
