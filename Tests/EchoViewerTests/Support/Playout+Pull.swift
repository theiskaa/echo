@testable import EchoViewer

extension Playout {
  /// Fills a whole chunk, as ``pull(into:frames:)`` does.
  ///
  /// - Parameter chunk: The chunk to fill, interleaved; its length says how many frames.
  mutating func pull(into chunk: inout [Float]) {
    pull(into: &chunk, frames: chunk.count / channels)
  }
}
