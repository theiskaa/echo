import EchoLink
import Foundation

extension ClipboardCopy {
  /// The files it holds; nil for anything else.
  var files: [URL]? {
    guard case .files(let files) = self else {
      return nil
    }
    return files
  }
}
