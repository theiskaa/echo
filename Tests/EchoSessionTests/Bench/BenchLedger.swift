#if DEBUG
  import Foundation
  import Synchronization

  @testable import EchoViewer

  /// Everything one bench run saw, on the one clock both ends share in the same process: each frame's capture, encode
  /// and size, each picture the viewer showed and when, each key sent and when the shared Mac posted it, and when each
  /// phase of the screen began.
  final class BenchLedger: Sendable {
    struct Encoded: Sendable {
      let capturedAt: UInt64
      var encodedAt: UInt64 = 0
      var bytes = 0
      let qp: UInt8
      let key: Bool
      let sharpening: Bool
    }

    struct Shown: Sendable {
      let generation: UInt32
      let frame: UInt32
      let qp: UInt8
      let sharpening: Bool
      let key: Bool
      let presented: UInt64
    }

    private struct State {
      var encoded: [UInt64: Encoded] = [:]
      var shown: [Shown] = []
      var keysSent: [UInt64] = []
      var keysPosted: [UInt64] = []
      var asks: [UInt64] = []
      var phases: [(BenchScene.Phase, UInt64)] = []
    }

    private let state = Mutex(State())

    private static func key(_ generation: UInt32, _ id: UInt32) -> UInt64 {
      UInt64(generation) << 32 | UInt64(id)
    }

    func encoding(generation: UInt32, id: UInt32, capturedAt: UInt64, qp: UInt8, key: Bool, sharpening: Bool) {
      let entry = Encoded(capturedAt: capturedAt, qp: qp, key: key, sharpening: sharpening)
      state.withLock { $0.encoded[Self.key(generation, id)] = entry }
    }

    func encoded(generation: UInt32, id: UInt32, at: UInt64, bytes: Int) {
      state.withLock { state in
        state.encoded[Self.key(generation, id)]?.encodedAt = at
        state.encoded[Self.key(generation, id)]?.bytes = bytes
      }
    }

    func shown(_ tag: PictureTag, at presented: UInt64) {
      let entry = Shown(
        generation: tag.generation,
        frame: tag.frame,
        qp: tag.qp,
        sharpening: tag.isSharpening,
        key: tag.isKey,
        presented: presented
      )
      state.withLock { state in
        // A picture drawn again, as for a new viewport, is no new picture.
        guard state.shown.last.map({ $0.generation != tag.generation || $0.frame != tag.frame }) ?? true else {
          return
        }
        state.shown.append(entry)
      }
    }

    /// Whether nothing was shown yet.
    var isBlank: Bool {
      state.withLock { $0.shown.isEmpty }
    }

    func asked(at: UInt64) {
      state.withLock { $0.asks.append(at) }
    }

    func keySent(at: UInt64) {
      state.withLock { $0.keysSent.append(at) }
    }

    func keyPosted(at: UInt64) {
      state.withLock { $0.keysPosted.append(at) }
    }

    func phase(_ phase: BenchScene.Phase, at: UInt64) {
      state.withLock { $0.phases.append((phase, at)) }
    }

    /// What the run measured.
    ///
    /// - Parameter end: When the run ended.
    /// - Returns: The outcome.
    func outcome(end: UInt64) -> BenchOutcome {
      state.withLock { state in
        BenchOutcome(
          encoded: state.encoded,
          shown: state.shown.sorted { $0.presented < $1.presented },
          keysSent: state.keysSent,
          keysPosted: state.keysPosted,
          asks: state.asks,
          phases: state.phases,
          end: end
        )
      }
    }
  }
#endif
