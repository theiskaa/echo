import SwiftUI

extension EnvironmentValues {
  /// The discs the splash over this view may land on; nil where none plays, or once it is over.
  @Entry var splashLandings: SplashLandings?
  /// Whether a state's dot is a live Mac's in sight, which the splash may land on.
  @Entry var splashLandsOnDot = false
}
