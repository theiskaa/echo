import Foundation

// An app with a file open that it hasn't finished writing: it writes the rest when another asks to read the file.
final class UnsavedFile: NSObject, NSFilePresenter, Sendable {
  static let whole = Data("whole".utf8)

  let file: URL
  let presentedItemOperationQueue = OperationQueue()
  // Called in place of writing the rest, which then never comes; nil writes it.
  private let neverSaves: (@Sendable () -> Void)?

  var presentedItemURL: URL? {
    file
  }

  init(_ file: URL, neverSaves: (@Sendable () -> Void)? = nil) {
    self.file = file
    self.neverSaves = neverSaves
  }

  func savePresentedItemChanges(completionHandler: @escaping @Sendable ((any Error)?) -> Void) {
    if let neverSaves {
      return neverSaves()
    }
    do {
      try Self.whole.write(to: file)
      completionHandler(nil)
    } catch {
      completionHandler(error)
    }
  }
}
