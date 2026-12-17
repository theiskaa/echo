import EchoViewer
import SwiftUI

/// Echo on iOS: one window, its Macs in a sidebar beside the page of the one chosen, with Echo's items in the menu
/// bar.
public struct EchoScene: Scene {
  private let kind: DeviceKind
  // The audio session every window's speakers share, made once for the app's life.
  @State private var speakers = SpeakerSession.live()
  // What the app reads of its bundle and its launch, read once for the app's life, which its windows take from.
  @State private var configuration = MobileConfiguration.live()

  /// Creates the scene.
  ///
  /// - Parameter kind: The kind of device it runs on.
  public init(kind: DeviceKind) {
    self.kind = kind
  }

  /// The scene's content.
  public var body: some Scene {
    WindowGroup {
      MobileRoot(kind: kind, speakers: speakers, configuration: $configuration)
    }
    .commands {
      MobileCommands()
    }
  }
}
