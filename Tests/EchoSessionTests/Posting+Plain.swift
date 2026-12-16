import CoreGraphics
import EchoLink
import EchoWire
import Foundation

@testable import EchoHost

extension Posting {
  /// Input as a test of two sessions gives it: with no pointer shape read, no focus followed, and no action refused;
  /// `finish` lets go of everything, and nothing is left to clean up after.
  init(
    post: @escaping @Sendable (InputMessage) -> Void,
    show: @escaping @Sendable (_ display: UInt32) -> Void,
    mayControl: @escaping @Sendable () -> Bool,
    point: @escaping @Sendable (_ x: UInt16, _ y: UInt16) async -> CGPoint?,
    drop: @escaping @Sendable (_ files: [URL], _ point: CGPoint) async -> Bool,
    copied: @escaping @Sendable () async -> ClipboardCopy?,
    again: @escaping @Sendable () async -> Void,
    copy: @escaping @Sendable (ClipboardFiles, @escaping @Sendable () -> Bool) async -> Bool,
    drags: DragLook,
    locks: AsyncStream<LockNotice>,
    finish: @escaping @Sendable () async -> Void
  ) {
    self.init(
      post: post,
      show: { display, _ in show(display) },
      mayControl: mayControl,
      point: point,
      drop: drop,
      copied: copied,
      again: again,
      copy: copy,
      drags: drags,
      locks: locks,
      pointerShape: nil,
      follow: { _, _ in },
      look: { _ in },
      focuses: AsyncStream { $0.finish() },
      refusals: AsyncStream { $0.finish() },
      release: finish,
      finish: {}
    )
  }
}
