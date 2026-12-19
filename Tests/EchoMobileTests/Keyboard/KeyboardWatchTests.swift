import EchoTestSupport
import Foundation
import GameController
import Synchronization
import Testing

@testable import EchoMobile

@MainActor
struct KeyboardWatchTests {
  @Test("it tells of a keyboard as it starts listening, says one is attached as one comes, and reads again as one goes")
  func changes() async {
    let center = NotificationCenter()
    let attached = Mutex(false)
    var changes = KeyboardWatch.changes(in: center) { attached.withLock { $0 } }
      .makeAsyncIterator()
    #expect(await changes.next() == false)
    center.post(name: .GCKeyboardDidConnect, object: nil)
    #expect(await changes.next() == true)
    // Two were attached and one goes: the other stays.
    attached.withLock { $0 = true }
    center.post(name: .GCKeyboardDidDisconnect, object: nil)
    #expect(await changes.next() == true)
    attached.withLock { $0 = false }
    center.post(name: .GCKeyboardDidDisconnect, object: nil)
    #expect(await changes.next() == false)
  }
}
