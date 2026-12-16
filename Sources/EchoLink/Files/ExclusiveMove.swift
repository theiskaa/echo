import Foundation
import System

/// A move into a folder that takes a name only while nothing has it: the name is checked and taken in one step, so
/// when another writer, such as the Files app, makes the same name first, the move is ``Outcome/taken``, nothing moves
/// and both items stay whole. Both folders are held open, and each name is one plain component inside its folder.
struct ExclusiveMove: Sendable {
  /// What became of one move.
  enum Outcome: Equatable, Sendable {
    /// The item is in the folder under the name.
    case moved
    /// Something has the name already, a link that leads nowhere too; nothing moved.
    case taken
    /// It couldn't be moved; nothing moved.
    case failed
  }

  /// Moves the item called `name` in `source` to `target` in `folder`.
  var move: @Sendable (_ name: String, _ source: FileDescriptor, _ target: String, _ folder: FileDescriptor) -> Outcome
  /// Where a folder held open is now; nil when that can't be read, or the path read names another folder by the time
  /// it is checked.
  var place: @Sendable (_ folder: FileDescriptor) -> URL?
}
