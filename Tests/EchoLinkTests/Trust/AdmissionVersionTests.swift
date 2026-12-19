import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

/// This version against installed builds of version 4, each way, as a version 4 build writes and reads its first
/// messages: neither side fails to read the other's, and each says the other is of another version, and which is
/// newer, so each says which to update.
@Suite(.timeLimit(.minutes(1)))
struct AdmissionVersionTests {
  private let viewerKey = KeyHash.sample("Home")
  private let hostKey = KeyHash.sample("work")

  @Test("a device of this version opening a version 4 Mac hears the Mac is older, and the Mac reads it as newer")
  func newDeviceOldMac() async throws {
    let (link, send, received, close) = Link.facingVersionFour(local: viewerKey, peer: hostKey)
    // Unstructured: a test that fails before the welcome goes ends at once, rather than waiting on an entry that
    // waits on the welcome.
    let entering = Task {
      await Result { () async throws(LinkError) -> String in
        try await Admission.enter(
          link,
          calling: "work",
          as: "Home",
          device: .iPad,
          knowsMac: true,
          pause: ManualClock.never
        ) { _ in true }
      }
    }
    // The version 4 Mac reads the hello only as far as its version, answers with a welcome of its own, and closes,
    // whatever it made of the hello.
    let heard = await Result { () async throws -> VersionFour.Heard in try VersionFour.read(try await received()) }
    try send(VersionFour.welcome(name: "work", paired: false))
    close()
    let outcome = await entering.value
    #expect(try heard.get() == .otherVersion(WireVersion.current))
    #expect(WireVersion.current > VersionFour.version)
    #expect(throws: LinkError.otherVersion(newer: false)) { try outcome.get() }
  }

  @Test("a version 4 device opening a Mac of this version is told the Mac is newer, and the Mac reads it as older")
  func oldDeviceNewMac() async throws {
    let (link, send, received, close) = Link.facingVersionFour(local: hostKey, peer: viewerKey)
    try send(VersionFour.hello(name: "Home"))
    let approval = Approval(begin: { true }, ask: { _ in true }, remember: { _ in })
    let outcome = await Result { () async throws(LinkError) -> Hello in
      try await Admission.admit(link, as: "work", paired: true, approval: approval, pause: ManualClock.never)
    }
    // Closed first, so a Mac that sent nothing ends the read rather than holding it.
    close()
    #expect(throws: LinkError.otherVersion(newer: false)) { try outcome.get() }
    // The welcome goes at this version, which the version 4 device reads only as far as its version: newer.
    #expect(try VersionFour.read(try await received()) == .otherVersion(WireVersion.current))
  }

  @Test("the version 4 build a test plays reads its own first messages, and refuses one cut short or with more after")
  func versionFourReads() throws {
    #expect(try VersionFour.read(VersionFour.hello(name: "Home")) == .hello("Home"))
    #expect(try VersionFour.read(VersionFour.welcome(name: "work", paired: true)) == .welcome("work", paired: true))
    // This version's hello of version 4's number, its kind of device after the name, as a version 4 build reads it.
    var longer = VersionFour.hello(name: "Home") + Data([3])
    longer[0] += 1
    #expect(throws: VersionFour.Unreadable()) { try VersionFour.read(longer) }
    var shorter = VersionFour.welcome(name: "work", paired: true)
      .dropLast()
    shorter[shorter.startIndex] -= 1
    #expect(throws: VersionFour.Unreadable()) { try VersionFour.read(Data(shorter)) }
  }
}
