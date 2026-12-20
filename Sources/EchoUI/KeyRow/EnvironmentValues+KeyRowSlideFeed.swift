import SwiftUI

extension EnvironmentValues {
  /// Where the device's slide meets ⌘ in a middle of the keys row that scrolls; nil where the device brings none, and
  /// ⌘'s hold there is its button's.
  @Entry public var keyRowSlideFeed: KeyRowSlideFeed?
}
