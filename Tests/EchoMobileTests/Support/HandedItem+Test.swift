import EchoTestSupport
import Foundation

@testable import EchoMobile

extension HandedItem {
  /// An item that hands over a file of a few bytes under the name it is given, at once, or fails to.
  ///
  /// - Parameters:
  ///   - name: The app's name for it.
  ///   - types: The types it offers.
  ///   - fails: Whether its copy fails.
  ///   - copies: Told each copy started, with its choice.
  ///   - told: Told each copy started too, for a test that waits for one.
  /// - Returns: The item.
  static func written(
    _ name: String,
    types: [String] = ["com.adobe.pdf"],
    fails: Bool = false,
    copies: Recorder<ItemChoice> = Recorder(),
    told: Told<ItemChoice> = Told()
  ) -> HandedItem {
    HandedItem(types: types, name: name, loadsPicture: false) { choice, folder, named, copied in
      copies.record(choice)
      told.record(choice)
      let place = folder.appending(path: named ?? name, directoryHint: .notDirectory)
      let contents = Data(name.utf8)
      guard !fails, (try? contents.write(to: place)) != nil else {
        copied(nil)
        return {}
      }
      copied(place)
      return {}
    }
  }

  /// An item whose app never hands it over, until stopped: then its copy ends with nothing.
  ///
  /// - Parameters:
  ///   - name: The app's name for it.
  ///   - stops: Told each time it is stopped.
  /// - Returns: The item.
  static func neverHanded(_ name: String, stops: Recorder<String>) -> HandedItem {
    HandedItem(types: ["com.adobe.pdf"], name: name, loadsPicture: false) { _, _, _, copied in
      {
        stops.record(name)
        copied(nil)
      }
    }
  }

  /// A link, which Echo never takes as a file.
  static let link = HandedItem(types: ["public.url"], name: nil, loadsPicture: false) { _, _, _, _ in {} }
}
