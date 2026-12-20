import SwiftUI

extension EnvironmentValues {
  /// Where a finger meets the keys row's keys pressed as they are touched, which the device brings
  /// (``KeyRowPressFeed``); nil where none does, as on a Mac, which never draws the row.
  @Entry public var keyRowPressFeed: KeyRowPressFeed?
}
