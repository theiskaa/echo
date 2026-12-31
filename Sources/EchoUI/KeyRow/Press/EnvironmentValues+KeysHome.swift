import SwiftUI

extension EnvironmentValues {
  /// Which of the keys' places a key is in, for a finger to find it only while the keys are there
  /// (``KeyRowPressFeed/home``).
  @Entry var keysHome = KeysHome.row
}
