#if DEBUG
  import SwiftUI

  /// What stands where the camera does in a sample, a preview, and a debug build launched to read a code's text with
  /// no camera: the dark of a camera that sees nothing, with the scanner's symbol.
  public struct ScanStandIn: View {
    /// Creates the stand-in.
    public init() {}

    /// The view's content.
    public var body: some View {
      Image(systemName: "qrcode.viewfinder")
        .font(Typography.hero)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .environment(\.colorScheme, .dark)
        .accessibilityHidden(true)
    }
  }

  #Preview("Where the camera stands") {
    ScanStandIn()
      .frame(width: 390, height: 390)
  }
#endif
