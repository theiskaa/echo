import SwiftUI

extension EnvironmentValues {
  /// The clock a view times its waits on, such as how long a key of the keys row is held before it counts as a hold:
  /// the wall clock unless a front end sets its own.
  @Entry public var clock: any Clock<Duration> = ContinuousClock()
}
