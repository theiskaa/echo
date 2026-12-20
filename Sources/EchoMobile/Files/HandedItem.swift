import Foundation

/// One item another app hands Echo, dragged onto the picture or copied, as a seam: the system's item provider on iOS
/// (``live(_:)``), a test's own elsewhere. What it offers is read at once; its file is copied only when asked, into a
/// folder of Echo's own, as the system takes back what it lent once the drop or the paste is over.
nonisolated struct HandedItem: Sendable {
  /// What it ends as once copied: where its file was put, or nil when it couldn't be.
  typealias Copied = @Sendable (URL?) -> Void

  /// The types it offers, best first.
  var types: [String]
  /// The name the app gives it, if any, often without its extension.
  var name: String?
  /// Whether it can be read as a picture.
  var loadsPicture: Bool
  /// Starts copying it as the choice says into the folder given, which is there already, under the name given, or the
  /// name of the file the app writes where none is, telling `copied` once, from any thread, where it was put; returns
  /// what stops it, which tells `copied` nil if it hadn't ended.
  var copy:
    @Sendable (_ choice: ItemChoice, _ folder: URL, _ name: String?, _ copied: @escaping Copied) -> @Sendable () -> Void

  /// How it is taken; nil when it is no file and no picture.
  var choice: ItemChoice? {
    let ending = name.map { ($0 as NSString).pathExtension }
    return ItemChoice.of(types, named: name != nil, ending: ending, loadsPicture: loadsPicture)
  }
}
