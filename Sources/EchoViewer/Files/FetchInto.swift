import EchoLink
import Foundation

/// Where what a fetch brings is written: a picture into memory, files into a folder of their own.
enum FetchInto {
  /// A picture, held whole in memory.
  case memory(HeldPicture)
  /// Files, through a store, under this folder.
  case folder(FileStore, URL)

  /// What writes there.
  var store: FileStore {
    switch self {
    case .memory(let picture): picture.store
    case .folder(let store, _): store
    }
  }
}
