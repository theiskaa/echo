import Foundation

extension HandedOver {
  /// Collects what an app hands over, each file or a failure, until as many came as it promised by then, or the
  /// results end.
  ///
  /// - Parameters:
  ///   - results: Each file handed over, or nil for one that failed.
  ///   - promised: How many files were promised, as known so far.
  /// - Returns: The files, and how many promised never came.
  package static func gather(_ results: AsyncStream<URL?>, promised: () -> Int) async -> (files: [URL], missed: Int) {
    var files: [URL] = []
    var heard = 0
    for await url in results {
      heard += 1
      if let url {
        files.append(url)
      }
      if heard >= promised() {
        break
      }
    }
    return (files, max(0, promised() - files.count))
  }
}
