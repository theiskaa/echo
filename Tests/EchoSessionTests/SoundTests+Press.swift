import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost
@testable import EchoViewer

// A press marks the output as it is made, not when the session takes it in, and the output it marked is read as the
// press goes on, never a notice of its going.
extension SoundTests {
  @Test("headphones out after a press, before the session took it in, stop it; a press on the speaker then plays")
  func outputLostBeforePressTaken() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let (speaker, mac, states) = (Speaker(), Mac(), Recorder<ViewerState>())
    // The first speaker is held as it opens, so the session takes in nothing meanwhile.
    let (held, release) = AsyncStream<Void>.makeStream()
    let (entered, enter) = AsyncStream<Void>.makeStream()
    speaker.opening.withLock {
      $0 = {
        enter.yield()
        for await _ in held {
          break
        }
      }
    }
    let session = session(speaker, states: states)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Void? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: mac.sounding, ended: ended)
    defer { release.finish() }
    await eventually { Self.sound(states) == .off && Self.picturing(states) }
    session.wantSound(true)
    for await _ in entered {
      break
    }
    // Stopped and pressed again on the headphones, which go before the session takes the press in.
    session.wantSound(false)
    session.wantSound(true)
    speaker.headphonesOut()
    release.finish()
    await eventually {
      Self.sound(states) == .off && speaker.counts.withLock { $0.opened == 2 && $0.stopped == 2 }
    }
    await settle()
    #expect(Self.sound(states) == .off)
    #expect(mac.started.withLock { $0 } == 0)
    // Pressed now, on the speaker that took over, it plays.
    session.wantSound(true)
    await eventually { Self.sound(states) == .on }
    #expect(mac.started.withLock { $0 } == 1)
    end.yield(.goodbye)
    _ = await watching
    close()
    _ = await shared
  }
}
