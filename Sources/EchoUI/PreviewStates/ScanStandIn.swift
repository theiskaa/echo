#if DEBUG
  import SwiftUI

  /// What stands where the camera does in a sample, a preview, and a debug build launched to read a code's text with
  /// no camera: the dark of a camera that sees nothing.
  public struct ScanStandIn: View {
    /// Creates the stand-in.
    public init() {}

    /// The view's content.
    public var body: some View {
      Color.black
        .accessibilityHidden(true)
    }
  }

  #Preview("Where the camera stands") {
    ScanStandIn()
      .frame(width: 390, height: 390)
  }
#endif
