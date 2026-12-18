import EchoLink
import EchoWire
import Foundation

// Files brought to a device that keeps them in a folder of its own, as an iPhone or iPad does.
extension Fetches {
  /// Files whole, on a device that saves them in a folder for the Mac they came from rather than on its clipboard: the
  /// fetch claims its place first, so a cancel before that keeps nothing and one after comes too late; then each item
  /// moves there under a free name, and the other Mac is told they were saved, or that they couldn't be when one
  /// didn't move. What didn't move goes with what is left of the arrival; none moved, none is kept. One saved where it
  /// can't be told for sure, as into a folder renamed meanwhile, is saved still, under the name it came by.
  ///
  /// - Parameters:
  ///   - files: The items, where they arrived.
  ///   - store: The store they arrived through, whose folder goes once they moved out of it.
  ///   - stream: The fetch's stream.
  /// - Returns: How the fetch ended.
  func save(
    _ files: [URL],
    arrivedIn store: FileStore,
    on stream: SideStream<FileMessage>
  ) async -> FetchReport.Stage {
    guard claim() else {
      store.discard()
      try? await stream.send(.failed(.cancelled))
      return .ended(.failed(.cancelled))
    }
    let saved = bringing.folder.keep(files)
    store.discard()
    let count = files.count - saved.left.count
    guard count > 0, let first = saved.moved.first ?? files.first else {
      try? await stream.send(.failed(.couldntWrite))
      return .ended(.failed(.couldntWrite))
    }
    try? await stream.send(
      saved.isWhole ? .landed(FileLanding(outcome: .saved, name: first.lastPathComponent)) : .failed(.couldntWrite)
    )
    return .saved(saved.moved, saved: count, of: files.count)
  }
}
