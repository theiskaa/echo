import SwiftUI

extension EnvironmentValues {
  /// The namespace the keys row's cards name their glass in (``KeyRowGlassID``), inside the one container they share
  /// with the watching bar; nil where nothing turns into them, and with Reduce Motion, where they only fade.
  @Entry var keyRowGlass: Namespace.ID?
}
