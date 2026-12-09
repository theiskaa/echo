import SwiftUI

/// Echo on an iPad: one window, its Macs in a sidebar beside the page of the one chosen, with Echo's items in the menu
/// bar.
public struct EchoScene: Scene {
  private let kind: DeviceKind

  /// Creates the scene.
  ///
  /// - Parameter kind: The kind of device it runs on.
  public init(kind: DeviceKind) {
    self.kind = kind
  }

  /// The scene's content.
  public var body: some Scene {
    WindowGroup {
      MobileRoot(kind: kind)
    }
    .commands {
      MobileCommands()
    }
  }
}
