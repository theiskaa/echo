import EchoLink
import Foundation

/// Files or a picture read for one ⌘V, at the change count they were copied at: what they send once their app handed
/// them over. Files go only when all of them came, as a paste of some of what was copied would paste something the
/// person never copied. Their folder is kept while the copy is, and while its transfer goes (``StagedFolder``); the
/// copy goes as its ⌘V lets it go, sent or not.
@MainActor
final class StagedCopy {
  /// The change count of the clipboard the copy was read at.
  let count: Int
  private let outcome: Task<Result<ClipboardCopy, PasteMiss>, Never>
  private let folder: StagedFolder?
  private let handing: ItemHandOver?

  /// A picture, ready as it was read.
  ///
  /// - Parameters:
  ///   - png: The picture's PNG bytes.
  ///   - count: The change count it was read at.
  init(picture png: Data, count: Int) {
    self.count = count
    // Unstructured: a picture is ready as it was read, so this ends at once.
    outcome = Task { .success(.picture(png)) }
    folder = nil
    handing = nil
  }

  /// Files their app is handing over, waited for from now, for at most `patience`.
  ///
  /// - Parameters:
  ///   - handing: The hand-over, begun as the paste read them.
  ///   - count: The change count they were read at.
  ///   - patience: How long the app has to hand them over.
  ///   - pause: Waits for a while, or throws once cancelled.
  init(
    files handing: ItemHandOver,
    count: Int,
    patience: Duration,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) {
    self.count = count
    self.handing = handing
    let folder = StagedFolder(handing.folder)
    self.folder = folder
    // Unstructured: waits for the app within the patience; the copies stop at its end. Not ready in time, or one that
    // failed, and none of them goes.
    outcome = Task {
      let (handed, ranOut) = await handing.received(within: patience, pause: pause)
      guard let handed, handed.missed == 0 else {
        ItemHandOver.remove(folder.url)
        return .failure(ranOut ? .notReady : .notCopied)
      }
      return .success(.files(handed.files))
    }
  }

  isolated deinit {
    handing?.stop()
    folder?.letGo()
  }

  /// What the copy sends, once its app handed it over: the files or the picture, or why nothing goes.
  func sent() async -> Result<ClipboardCopy, PasteMiss> {
    await outcome.value
  }

  /// A transfer of the copy begins: its files are kept until it is over.
  ///
  /// - Returns: What lets go of them, once it is over.
  func hold() -> @Sendable () -> Void {
    guard let folder else {
      return {}
    }
    return folder.hold()
  }
}
