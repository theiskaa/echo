import EchoFront
import Foundation

/// Items another app let go on the picture, as files promised to Echo, the way a Mac takes what Photos and Mail
/// promise: each file or picture Echo takes starts being copied into a folder of Echo's own the moment the drop is
/// read, before the system takes back what it lent, and goes once they are all copied or the app's patience runs out;
/// what never came counts as missed.
enum ItemDrop {
  /// How long an app has to hand over what was dropped: Photos can take seconds to make a file of a photo.
  static let patience = Duration.seconds(60)

  /// What was let go: what the card calls it, how many items go, and waiting for their copies.
  ///
  /// - Parameters:
  ///   - items: The items dropped, in the order the app gave them.
  ///   - base: Echo's own folder for what other apps hand it.
  ///   - pause: Waits for a while, or throws once cancelled.
  /// - Returns: The drop; nil when none of the items is a file or a picture. One Echo couldn't make a folder for, as
  ///   the device is out of room, is taken and comes to nothing, so the card says it failed.
  static func dropped(
    _ items: [HandedItem],
    into base: URL,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) -> Dropped? {
    guard let (name, count) = ItemHandOver.described(items) else {
      return nil
    }
    guard let handing = try? ItemHandOver.start(items, in: base) else {
      return .promised(name: name, count: count) { nil }
    }
    return .promised(name: handing.name, count: handing.count) {
      await handing.received(within: patience, pause: pause)
        .handed
    }
  }

  /// Whether a drag holds anything Echo takes: a file or a picture.
  ///
  /// - Parameter items: The items dragged.
  /// - Returns: Whether it does.
  static func takes(_ items: [HandedItem]) -> Bool {
    items.contains { $0.choice != nil }
  }
}
