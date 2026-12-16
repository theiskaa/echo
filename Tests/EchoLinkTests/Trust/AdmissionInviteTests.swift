import CryptoKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

struct AdmissionInviteTests {
  /// A shared Mac's door as its service keeps it: the invites it holds, one exchange at a time, and who was asked.
  private final class Door: Sendable {
    let invites = Mutex(Invites())
    let exchanging = Mutex(false)
    let asked = Recorder<PairingRequest>()
    let saved = Recorder<String>()
    let begun = Recorder<Bool>()

    func approval(
      for link: Link,
      spend: (@Sendable (PairingBytes) async -> InviteSpent?)? = nil,
      answer: @escaping @Sendable () async -> Bool = { true }
    ) -> Approval {
      let (mac, viewer) = (link.local, link.peer)
      return Approval(
        begin: {
          let began = self.exchanging.withLock { busy in
            defer { busy = true }
            return !busy
          }
          self.begun.record(began)
          return began
        },
        check: { proof in self.invites.withLock { $0.check(proof, mac: mac, viewer: viewer, at: .zero) } },
        spend: spend ?? { proof in self.invites.withLock { $0.spend(proof, mac: mac, viewer: viewer, at: .zero) } },
        ask: { request in
          self.asked.record(request)
          return await answer()
        },
        remember: { viewer in self.saved.record(viewer.name) }
      )
    }

    func isGood(_ invite: Invite, from viewer: KeyHash) -> Bool {
      let proof = InviteProof.make(with: SymmetricKey(data: invite.secret), mac: invite.keyHash, viewer: viewer)
      return invites.withLock { $0.check(proof, mac: invite.keyHash, viewer: viewer, at: .zero) } == nil
    }
  }

  private let viewerKey = KeyHash.sample("viewer")
  private let hostKey = KeyHash.sample("host")
  private var invite: Invite {
    .sample(for: hostKey)
  }

  private func door(showing invite: Invite? = nil) -> Door {
    let door = Door()
    if let invite {
      door.invites.withLock { $0.show(invite.secret, at: .zero) }
    }
    return door
  }

  private func enter(
    _ viewer: Link,
    knowsMac: Bool = false,
    with invite: Invite?,
    asking: @escaping @Sendable () -> Void = {},
    confirm: @escaping @Sendable (PairingCode) async -> Bool = { _ in true }
  ) async throws(LinkError) -> String {
    try await Admission.enter(
      viewer,
      calling: "work",
      as: "Home",
      device: .mac,
      knowsMac: knowsMac,
      invite: invite,
      asking: asking,
      pause: ManualClock.never,
      confirm: confirm
    )
  }

  @Test("a viewer with an invite sends its proof in place of the commitment, made of the secret and both keys")
  func sendsProof() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let invite = invite
    async let entered = try? enter(viewer, with: invite)
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "work", paired: false)))
    let proof = InviteProof.make(with: SymmetricKey(data: invite.secret), mac: hostKey, viewer: viewerKey)
    #expect(try await host.control.receive() == .pairInvite(PairInvite(proof: proof)))
    #expect(proof.data != invite.secret)
    close()
    _ = await entered
  }

  @Test("a good proof asks the person with no code to compare, and lets the viewer in once they allow it")
  func allowed() async throws {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let door = door(showing: invite)
    let steps = Recorder<String>()
    async let viewerName = Admission.admit(
      host,
      as: "work",
      paired: false,
      approval: door.approval(for: host),
      pause: ManualClock.never
    )
    let hostName = try await enter(
      viewer,
      with: invite,
      asking: { steps.record("asking") },
      confirm: { _ in
        steps.record("compared")
        return true
      }
    )
    #expect(hostName == "work")
    #expect(try await viewerName == Hello(name: "Home", device: .mac))
    #expect(door.asked.all.map(\.name) == ["Home"])
    #expect(door.asked.last?.code == nil)
    #expect(door.saved.all == ["Home"])
    #expect(steps.all == ["asking"])
    #expect(!door.isGood(invite, from: viewerKey))
  }

  @Test("a proof that matches no invite is answered invite spent, ran out, before any exchange, and asks nobody")
  func ranOut() async {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let door = door()
    async let hostSide: Void = {
      await #expect(throws: LinkError.inviteSpent("Home", used: false)) {
        try await Admission.admit(
          host,
          as: "work",
          paired: false,
          approval: door.approval(for: host),
          pause: ManualClock.never
        )
      }
    }()
    await #expect(throws: LinkError.inviteSpent("work", used: false)) {
      try await enter(viewer, with: invite)
    }
    await hostSide
    #expect(door.asked.all.isEmpty)
    #expect(door.begun.all.isEmpty)
  }

  @Test("a second proof for a used invite is answered invite spent, used, while the first request still waits")
  func usedWhileWaiting() async throws {
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let second = Link.memoryPair(viewer: KeyHash.sample("another device"), host: hostKey)
    let door = door(showing: invite)
    let (answers, answer) = AsyncStream<Bool>.makeStream()
    async let firstAdmitted = Admission.admit(
      first.host,
      as: "work",
      paired: false,
      approval: door.approval(
        for: first.host,
        answer: {
          for await allowed in answers {
            return allowed
          }
          return false
        }
      ),
      pause: ManualClock.never
    )
    async let firstEntered = enter(first.viewer, with: invite)
    await eventually { door.asked.all.count == 1 }
    async let secondAdmitted = try? Admission.admit(
      second.host,
      as: "work",
      paired: false,
      approval: door.approval(for: second.host),
      pause: ManualClock.never
    )
    await #expect(throws: LinkError.inviteSpent("work", used: true)) {
      try await enter(second.viewer, with: invite)
    }
    #expect(await secondAdmitted == nil)
    #expect(door.asked.all.count == 1)
    answer.yield(true)
    #expect(try await firstEntered == "work")
    #expect(try await firstAdmitted == Hello(name: "Home", device: .mac))
  }

  @Test("a good proof while another exchange waits is answered no, as a code is, and its invite stays good")
  func busy() async {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let door = door(showing: invite)
    door.exchanging.withLock { $0 = true }
    async let hostSide: Void = {
      await #expect(throws: LinkError.declined("Home")) {
        try await Admission.admit(
          host,
          as: "work",
          paired: false,
          approval: door.approval(for: host),
          pause: ManualClock.never
        )
      }
    }()
    await #expect(throws: LinkError.declined("work")) {
      try await enter(viewer, with: invite)
    }
    await hostSide
    #expect(door.asked.all.isEmpty)
    #expect(door.isGood(invite, from: viewerKey))
  }

  @Test("an invite that ended between its check and its use is answered invite spent, and asks nobody")
  func endedMeanwhile() async {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let door = door(showing: invite)
    async let hostSide = try? Admission.admit(
      host,
      as: "work",
      paired: false,
      approval: door.approval(for: host, spend: { _ in .ranOut }),
      pause: ManualClock.never
    )
    await #expect(throws: LinkError.inviteSpent("work", used: false)) {
      try await enter(viewer, with: invite)
    }
    #expect(await hostSide == nil)
    #expect(door.asked.all.isEmpty)
  }

  @Test("a proof made by another device is not taken from this one: it matches no invite here")
  func relayed() async throws {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let door = door(showing: invite)
    async let hostSide = try? Admission.admit(
      host,
      as: "work",
      paired: false,
      approval: door.approval(for: host),
      pause: ManualClock.never
    )
    let secret = SymmetricKey(data: invite.secret)
    let others = InviteProof.make(with: secret, mac: hostKey, viewer: KeyHash.sample("the device that scanned"))
    try await viewer.control.send(.hello(Hello(name: "Home", device: .mac)))
    _ = try await viewer.control.receive()
    try await viewer.control.send(.pairInvite(PairInvite(proof: others)))
    #expect(try await viewer.control.receive() == .inviteSpent(.ranOut))
    #expect(await hostSide == nil)
    #expect(door.asked.all.isEmpty)
    #expect(door.isGood(invite, from: KeyHash.sample("the device that scanned")))
  }

  @Test("a Mac whose key isn't the invite's is refused before a word is said: no proof, and no pairing by the code")
  func anotherMacsInvite() async {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let door = door()
    async let hostSide = try? Admission.admit(
      host,
      as: "work",
      paired: false,
      approval: door.approval(for: host),
      pause: ManualClock.never
    )
    await #expect(throws: LinkError.otherKey("work")) {
      try await enter(viewer, with: .sample(for: KeyHash.sample("another Mac")))
    }
    close()
    #expect(await hostSide == nil)
    #expect(door.asked.all.isEmpty)
  }

  @Test("a viewer that forgot a Mac which still knows it is let in when the invite's key is the link's, and only then")
  func forgottenHere() async throws {
    let door = door()
    let scanned = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let welcomed = try? Admission.admit(
      scanned.host,
      as: "work",
      paired: true,
      approval: door.approval(for: scanned.host),
      pause: ManualClock.never
    )
    #expect(try await enter(scanned.viewer, with: invite) == "work")
    _ = await welcomed
    let other = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let welcomedAgain = try? Admission.admit(
      other.host,
      as: "work",
      paired: true,
      approval: door.approval(for: other.host),
      pause: ManualClock.never
    )
    await #expect(throws: LinkError.otherKey("work")) {
      try await enter(other.viewer, with: .sample(for: KeyHash.sample("another Mac")))
    }
    other.close()
    _ = await welcomedAgain
  }

  @Test("a viewer that thought a Mac paired sends its proof when the welcome says it isn't, and is asked about")
  func forgottenThere() async throws {
    let (viewer, host, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let door = door(showing: invite)
    async let viewerName = Admission.admit(
      host,
      as: "work",
      paired: false,
      approval: door.approval(for: host),
      pause: ManualClock.never
    )
    #expect(try await enter(viewer, knowsMac: true, with: invite) == "work")
    #expect(try await viewerName == Hello(name: "Home", device: .mac))
    #expect(door.asked.last?.code == nil)
  }
}
