import Foundation
import Synchronization
import Testing

@testable import EchoHost

struct DragLookTests {
  @Test("a drag pasteboard read whole names its items at its count, and one that moved while read names nothing")
  func readWhole() {
    let files = [URL(filePath: "/d/a")]
    let steady = DragLook.read(count: { 4 }, items: { (files, 0) })
    #expect(steady == DragLook.Named(count: 4, files: files, promises: 0))
    let counts = Mutex(4)
    let moved = DragLook.read(
      count: {
        counts.withLock { count in
          defer { count += 1 }
          return count
        }
      },
      items: { (files, 1) }
    )
    #expect(moved == DragLook.Named(count: 5, files: [], promises: 0))
  }
}
