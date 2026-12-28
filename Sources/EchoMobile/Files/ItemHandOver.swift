import EchoFront
import Foundation

/// Items another app handed Echo, dragged onto the picture or copied, each being copied into a new folder of Echo's
/// own from the moment the person let them go or pasted them, as the system takes back what it lent once that is
/// over; then waited for, within a patience. Each item goes into a folder of its own in it, so two of one name never
/// meet, and what came is in the order the items were chosen, however their copies ended. What no copy came of in time
/// counts as missed.
nonisolated struct ItemHandOver: Sendable {
  /// What the card calls the items while they come: the name of one, or how many.
  let name: String
  /// How many items are being copied.
  let count: Int
  /// The folder they are copied into, which goes with them.
  let folder: URL
  // Each item's own folder, in the order the items were chosen.
  private let places: [URL]
  private let results: AsyncStream<URL?>
  private let ending: AsyncStream<URL?>.Continuation
  private let stops: [@Sendable () -> Void]

  /// Starts copying every item Echo takes as a file or a picture into a new folder in `base`.
  ///
  /// - Parameters:
  ///   - items: The items, in the order the app gave them.
  ///   - base: Echo's own folder for what other apps hand it.
  /// - Returns: The hand-over; nil when no item is a file or a picture.
  /// - Throws: Why the folder couldn't be made, as when the device is out of room.
  @MainActor
  static func start(_ items: [HandedItem], in base: URL) throws -> ItemHandOver? {
    let taken = items.compactMap { item in item.choice.map { (item, $0) } }
    guard let (name, count) = described(items) else {
      return nil
    }
    let folder = base.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try make(folder)
    let (results, result) = AsyncStream<URL?>.makeStream()
    var stops: [@Sendable () -> Void] = []
    let places = taken.indices.map { folder.appending(path: String($0), directoryHint: .isDirectory) }
    for ((item, choice), place) in zip(taken, places) {
      guard (try? make(place)) != nil else {
        result.yield(nil)
        continue
      }
      stops.append(item.copy(choice, place, choice.fileName(named: item.name)) { result.yield($0) })
    }
    return ItemHandOver(
      name: name,
      count: count,
      folder: folder,
      places: places,
      results: results,
      ending: result,
      stops: stops
    )
  }

  /// What a hand-over of items would be called on the card, and how many are taken: the name of one, or how many.
  ///
  /// - Parameter items: The items, in the order the app gave them.
  /// - Returns: The name and the count; nil when no item is a file or a picture.
  @MainActor
  static func described(_ items: [HandedItem]) -> (name: String, count: Int)? {
    let taken = items.compactMap { item in item.choice.map { (item, $0) } }
    guard let (item, choice) = taken.first else {
      return nil
    }
    return (ViewerWords.items(taken.count, named: choice.fileName(named: item.name)), taken.count)
  }

  /// Stops the copies still going, as nothing will wait for them; what came stays in the folder.
  func stop() {
    for stop in stops {
      stop()
    }
    ending.finish()
  }

  /// Waits for the copies, for at most `patience`, then stops those still going.
  ///
  /// - Parameters:
  ///   - patience: How long the app has to hand them over.
  ///   - pause: Waits for a while, or throws once cancelled.
  /// - Returns: What came, in the folder, and how many never did, nil when none came, and the folder goes; and whether
  ///   the patience ran out before all of them came or failed.
  func received(
    within patience: Duration,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async -> (handed: HandedOver?, ranOut: Bool) {
    let ending = ending
    // Unstructured: ends the wait if an app never hands over in time; cancelled once everything came.
    let waiting = Task {
      // A patience that ended just as everything came, and so was cancelled, didn't run out.
      guard (try? await pause(patience)) != nil, !Task.isCancelled else {
        return false
      }
      ending.finish()
      return true
    }
    let (files, missed) = await HandedOver.gather(results) { count }
    waiting.cancel()
    let ranOut = await waiting.value
    for stop in stops {
      stop()
    }
    guard !files.isEmpty else {
      Self.remove(folder)
      return (nil, ranOut)
    }
    return (HandedOver(files: files.sorted { order($0) < order($1) }, folder: folder, missed: missed), ranOut)
  }

  // Where a file came among the items, by the folder of its item it was copied into.
  private func order(_ file: URL) -> Int {
    let path = file.path(percentEncoded: false)
    return places.firstIndex { path.hasPrefix($0.path(percentEncoded: false)) } ?? places.count
  }
}
