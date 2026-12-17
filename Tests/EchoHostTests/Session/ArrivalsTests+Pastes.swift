import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

extension ArrivalsTests {
  @Test("pasted files go to Echo's own folder and onto the clipboard, never to Downloads")
  func pastedFiles() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let heard = Recorder<String>()
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: landing,
      arrived: { name, count in heard.record("\(name) \(count)") }
    )
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "report.pdf")))
    #expect(landing.kept.withLock { $0 } == [[URL(filePath: "/arriving/report.pdf")]])
    #expect(hands.pasted.withLock { $0 } == [.files([URL(filePath: "/kept/report.pdf")])])
    #expect(hands.drops.withLock { $0.isEmpty })
    #expect(landing.saved.withLock { $0.isEmpty } && landing.revealed.withLock { $0.isEmpty })
    #expect(heard.all == ["report.pdf 1"])
  }

  @Test("a paste let go of while it waits its turn is never pasted, nothing of it is kept, and the viewer hears so")
  func pasteLetGoSince() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    hands.pastesHeld.withLock { $0.on = true }
    let viewer = Mutex<Link?>(nil)
    // Unstructured: lets go on the input lane while the paste waits for its turn behind the input before it.
    let lettingGo = Task {
      await eventually { hands.waitingPastes == 1 }
      let link = viewer.withLock { $0 }
      try? await link?.input.send(.letGo(LetGo()))
      await eventually { hands.posted.withLock { $0.contains(.letGo(LetGo())) } }
      hands.letPastes()
    }
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: landing,
      before: { link in viewer.withLock { $0 = link } }
    )
    await lettingGo.value
    #expect(end == .failed(.cancelled))
    #expect(hands.pasted.withLock { $0.isEmpty })
    #expect(landing.kept.withLock { $0.isEmpty })
  }

  @Test("a paste is never pasted once the screen locked since its offer, even before the session hears of the lock")
  func pasteLockedSince() async throws {
    let hands = FakeHands()
    hands.pastesHeld.withLock { $0.on = true }
    // Unstructured: the screen locks and unlocks as posting knows it, while the paste waits for its turn.
    let locking = Task {
      await eventually { hands.waitingPastes == 1 }
      hands.lockState.withLock { $0.locks += 1 }
      hands.letPastes()
    }
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: FakeLanding()
    )
    await locking.value
    #expect(end == .failed(.cancelled))
    #expect(hands.pasted.withLock { $0.isEmpty })
  }

  @Test("a paste offered while the screen was locked never goes, though it is unlocked by the time it would")
  func pasteOfferedLocked() async throws {
    let hands = FakeHands()
    hands.pastesHeld.withLock { $0.on = true }
    let ended = Mutex(false)
    // Unstructured: the screen unlocks while the paste waits for its turn, if it ever waits.
    let unlocking = Task {
      await eventually { hands.waitingPastes == 1 || ended.withLock { $0 } }
      hands.lockState.withLock { $0.locked = false }
      hands.letPastes()
    }
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: FakeLanding(),
      before: { _ in hands.lockState.withLock { $0 = (true, 1) } }
    )
    ended.withLock { $0 = true }
    await unlocking.value
    #expect(end == .failed(.cancelled))
    #expect(hands.pasted.withLock { $0.isEmpty })
  }

  @Test("a pasted picture goes onto the clipboard from memory: nothing is written, and the banner stays as it was")
  func pastedPicture() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let heard = Recorder<String>()
    let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) + Data("picture".utf8)
    let end = try await drop(
      ["/Picture.png"],
      from: .bytes(png, at: URL(filePath: "/Picture.png")),
      as: .pastedPicture,
      hands: hands,
      landing: landing,
      arrived: { name, count in heard.record("\(name) \(count)") }
    )
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(hands.pasted.withLock { $0 } == [.picture(png)])
    #expect(landing.tree.paths.isEmpty)
    #expect(landing.kept.withLock { $0.isEmpty })
    #expect(heard.all.isEmpty)
  }

  @Test("a pasted photo of another kind than PNG goes onto the clipboard as a PNG made of it")
  func pastedPhoto() async throws {
    let hands = FakeHands()
    let end = try await drop(
      ["/Picture.jpeg"],
      from: .bytes(SamplePhoto.jpeg, at: URL(filePath: "/Picture.jpeg")),
      as: .pastedPicture,
      hands: hands,
      landing: FakeLanding()
    )
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.jpeg")))
    let png = try #require(HeldPicture.png(from: SamplePhoto.jpeg))
    #expect(hands.pasted.withLock { $0 } == [.picture(png)])
  }

  @Test("a paste the clipboard won't take fails, and the viewer hears so")
  func pasteNotTaken() async throws {
    let hands = FakeHands()
    hands.takesPastes.withLock { $0 = false }
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: FakeLanding()
    )
    #expect(end == .failed(.couldntWrite))
  }

  @Test("a pasted picture whose bytes are no picture fails before its turn with the input, and nothing is pasted")
  func pastedNotPicture() async throws {
    let hands = FakeHands()
    let end = try await drop(
      ["/Picture.png"],
      from: .bytes(Data("not a picture".utf8), at: URL(filePath: "/Picture.png")),
      as: .pastedPicture,
      hands: hands,
      landing: FakeLanding()
    )
    #expect(end == .failed(.badEntry))
    #expect(hands.pasted.withLock { $0.isEmpty })
    #expect(hands.pasteTurns.withLock { $0 } == 0)
  }

  @Test("a paste that arrives once this Mac locked leaves nothing there, and doesn't touch the clipboard")
  func pasteControlLost() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: landing,
      during: { viewer in
        hands.lock(true)
        // The session has heard the lock once its notice comes.
        while try await viewer.control.receive() != .notice(.locked) {}
      }
    )
    #expect(end == .failed(.cancelled))
    #expect(hands.pasted.withLock { $0.isEmpty })
    #expect(landing.tree.paths.isEmpty)
    #expect(landing.kept.withLock { $0.isEmpty })
  }

  @Test("a paste that arrives once the session's tasks ended never goes on the clipboard, as a newer copy may be there")
  func pasteAfterClose() async throws {
    let hands = FakeHands()
    let gate = InputGate(true)
    // The session's tasks end while the paste is still arriving.
    let end = try await arrived(["/d/report.pdf"], as: .pastedFiles, hands: hands, landing: FakeLanding(), gate: gate) {
      gate.close()
    }
    #expect(end == .failed(.cancelled))
    #expect(hands.pasted.withLock { $0.isEmpty })
  }

  @Test("a paste whose session closes while its files are kept never goes on the clipboard: asked again as it goes on")
  func pasteClosedWhileKept() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let gate = InputGate(true)
    landing.keeping.withLock { $0 = { gate.close() } }
    let end = try await arrived(["/d/report.pdf"], as: .pastedFiles, hands: hands, landing: landing, gate: gate)
    #expect(end == .failed(.cancelled))
    #expect(landing.kept.withLock { $0.count } == 1)
    #expect(hands.pasted.withLock { $0.isEmpty })
  }

  @Test("a paste the clipboard won't take leaves its files kept, for the kept folder's own time, and takes none back")
  func pasteNotTakenStaysKept() async throws {
    let hands = FakeHands()
    hands.takesPastes.withLock { $0 = false }
    let landing = FakeLanding()
    let end = try await arrived(
      ["/d/report.pdf"],
      as: .pastedFiles,
      hands: hands,
      landing: landing,
      gate: InputGate(true)
    )
    #expect(end == .failed(.couldntWrite))
    #expect(landing.kept.withLock { $0 } == [[URL(filePath: "/arriving/report.pdf")]])
  }

  @Test("a paste across a lock and an unlock while it arrives never goes on the clipboard, though it would go now")
  func pasteAcrossALock() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let gate = InputGate(true)
    let end = try await arrived(["/d/report.pdf"], as: .pastedFiles, hands: hands, landing: landing, gate: gate) {
      gate.lock(true)
      gate.lock(false)
    }
    #expect(end == .failed(.cancelled))
    #expect(gate.allows(.pastes))
    #expect(hands.pasted.withLock { $0.isEmpty })
    #expect(landing.kept.withLock { $0.isEmpty })
  }

  @Test("a paste whose control goes and comes back while its files are kept never goes on the clipboard")
  func pasteControlBackWhileKept() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let gate = InputGate(true)
    landing.keeping.withLock {
      $0 = {
        gate.set(false)
        gate.set(true)
      }
    }
    let end = try await arrived(["/d/report.pdf"], as: .pastedFiles, hands: hands, landing: landing, gate: gate)
    #expect(end == .failed(.cancelled))
    #expect(gate.allows(.pastes))
    #expect(hands.pasted.withLock { $0.isEmpty })
  }

  @Test("a paste whose items couldn't all be kept never goes on the clipboard, and the viewer hears they weren't saved")
  func pasteNotAllKept() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    landing.stays.withLock { $0 = ["b.txt"] }
    let tree = FileTree([
      "/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false), "/d/b.txt": .file(Data("b".utf8), runs: false),
    ])
    let end = try await drop(
      ["/d/a.txt", "/d/b.txt"],
      from: tree.source,
      as: .pastedFiles,
      hands: hands,
      landing: landing
    )
    #expect(end == .failed(.couldntWrite))
    #expect(hands.pasted.withLock { $0.isEmpty })
  }
}
