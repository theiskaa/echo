import SwiftUI

extension EnvironmentValues {
  /// Whether the keys stand on the middle's page that doesn't show while More has swapped the other in
  /// (``KeysSwapPage``): each key then reads as nothing, so VoiceOver finds the page that shows alone.
  @Entry var keysPageHidden = false
}
