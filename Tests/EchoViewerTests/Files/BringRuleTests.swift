import EchoLink
import EchoWire
import Testing

@testable import EchoViewer

struct BringRuleTests {
  private static func offered(_ bytes: UInt64, picture: Bool = false) throws -> FilesOffered {
    try #require(
      FilesOffered(id: 1, purpose: picture ? .pastedPicture : .pastedFiles, items: 1, bytes: bytes, name: "a")
    )
  }

  // One copy of files, by the first item's name.
  private static func file(_ name: String, items: UInt32 = 1, bytes: UInt64 = 1) throws -> FilesOffered {
    try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: items, bytes: bytes, name: name))
  }

  private static func choice(
    _ offered: FilesOffered,
    alone: BringAlone = .anything,
    asked: Bool = false,
    handedBack: Bool = false,
    writes: Bool = true,
    since: Duration? = .seconds(1)
  ) -> BringRule.Choice {
    BringRule.choice(
      for: offered,
      alone: alone,
      asked: asked,
      handedBack: handedBack,
      writes: writes,
      sinceLetGo: since,
      taken: false
    )
  }

  @Test("an offer up to 32 MiB is brought, and one a byte over waits to be asked")
  func limit() throws {
    #expect(Self.choice(try Self.offered(32 << 20)) == .bring)
    #expect(Self.choice(try Self.offered((32 << 20) + 1)) == .ask)
  }

  @Test("an offer in a visit where control was never taken is left")
  func neverControlled() throws {
    #expect(Self.choice(try Self.offered(1), writes: false) == .leave)
  }

  @Test("an offer with no let go before it, a second after one let go, or one more than 15 s after it, is left")
  func afterLetGo() throws {
    let offered = try Self.offered(1)
    #expect(Self.choice(offered, since: nil) == .leave)
    let taken = BringRule.choice(
      for: offered,
      alone: .anything,
      asked: false,
      writes: true,
      sinceLetGo: .seconds(1),
      taken: true
    )
    #expect(taken == .leave)
    #expect(Self.choice(offered, since: .seconds(15)) == .bring)
    #expect(Self.choice(offered, since: .milliseconds(15_001)) == .leave)
  }

  @Test("a picture over 64 MiB is never brought, and one of 64 MiB waits to be asked")
  func picture() throws {
    #expect(Self.choice(try Self.offered(HeldPicture.longest + 1, picture: true)) == .tooBig)
    #expect(Self.choice(try Self.offered(HeldPicture.longest, picture: true)) == .ask)
  }

  @Test("a device that takes anything by itself brings files and a picture up to 32 MiB alike")
  func anythingAlone() throws {
    #expect(Self.choice(try Self.offered(32 << 20), alone: .anything) == .bring)
    #expect(Self.choice(try Self.offered(32 << 20, picture: true), alone: .anything) == .bring)
    #expect(Self.choice(try Self.offered((32 << 20) + 1, picture: true), alone: .anything) == .ask)
  }

  @Test("a device that takes a picture alone brings a picture up to 32 MiB, and asks before files of any size")
  func pictureAlone() throws {
    #expect(Self.choice(try Self.offered(32 << 20, picture: true), alone: .picture) == .bring)
    #expect(Self.choice(try Self.offered((32 << 20) + 1, picture: true), alone: .picture) == .ask)
    #expect(Self.choice(try Self.offered(1), alone: .picture) == .ask)
    #expect(Self.choice(try Self.offered(32 << 20), alone: .picture) == .ask)
  }

  @Test("a device that takes a picture alone brings one picture file up to 32 MiB once control is given back")
  func pictureFileAlone() throws {
    for name in ["Screenshot.png", "photo.JPG", "IMG_0001.heic", "scan.tiff", "loop.gif", "web.webp"] {
      #expect(Self.choice(try Self.file(name), alone: .picture, handedBack: true) == .bring)
    }
    #expect(Self.choice(try Self.file("photo.jpg", bytes: 32 << 20), alone: .picture, handedBack: true) == .bring)
    #expect(Self.choice(try Self.file("photo.jpg", bytes: (32 << 20) + 1), alone: .picture, handedBack: true) == .ask)
    #expect(Self.choice(try Self.file("photo.jpg", items: 2), alone: .picture, handedBack: true) == .ask)
    #expect(Self.choice(try Self.file("photo.jpg", bytes: 0), alone: .picture, handedBack: true) == .ask)
    #expect(Self.choice(try Self.file("report.pdf"), alone: .picture, handedBack: true) == .ask)
    #expect(Self.choice(try Self.file("drawing.svg"), alone: .picture, handedBack: true) == .ask)
    #expect(Self.choice(try Self.file("photos"), alone: .picture, handedBack: true) == .ask)
    // A let go that only covered the picture, as the palette does, leaves even one picture file waiting for Bring.
    #expect(Self.choice(try Self.file("Screenshot.png"), alone: .picture, handedBack: false) == .ask)
  }

  @Test("a device that takes a picture alone still leaves what came without a let go and never brings one too big")
  func pictureAloneLeaves() throws {
    #expect(Self.choice(try Self.offered(1, picture: true), alone: .picture, since: nil) == .leave)
    #expect(Self.choice(try Self.offered(1, picture: true), alone: .picture, writes: false) == .leave)
    #expect(Self.choice(try Self.offered(HeldPicture.longest + 1, picture: true), alone: .picture) == .tooBig)
  }

  @Test("after a let go the person asked for, files of every size come at once on a device that asks before files")
  func askedBringsFiles() throws {
    #expect(Self.choice(try Self.offered(1), alone: .picture, asked: true) == .bring)
    #expect(Self.choice(try Self.offered(32 << 20), alone: .picture, asked: true) == .bring)
    #expect(Self.choice(try Self.offered((32 << 20) + 1), alone: .picture, asked: true) == .bring)
    #expect(Self.choice(try Self.offered(UInt64(Int64.max)), alone: .picture, asked: true) == .bring)
    #expect(Self.choice(try Self.offered((32 << 20) + 1), alone: .anything, asked: true) == .bring)
  }

  @Test("after a let go the person asked for, a picture up to the most held comes at once and one larger is too big")
  func askedPicture() throws {
    #expect(Self.choice(try Self.offered((32 << 20) + 1, picture: true), alone: .picture, asked: true) == .bring)
    #expect(Self.choice(try Self.offered(HeldPicture.longest, picture: true), alone: .picture, asked: true) == .bring)
    let tooBig = try Self.offered(HeldPicture.longest + 1, picture: true)
    #expect(Self.choice(tooBig, alone: .picture, asked: true) == .tooBig)
    #expect(Self.choice(tooBig, alone: .anything, asked: true) == .tooBig)
  }

  @Test("a let go the person asked for still leaves what came too late, a second offer, and a visit never controlled")
  func askedStillLeaves() throws {
    let offered = try Self.offered(1)
    #expect(Self.choice(offered, alone: .picture, asked: true, since: nil) == .leave)
    #expect(Self.choice(offered, alone: .picture, asked: true, since: .milliseconds(15_001)) == .leave)
    #expect(Self.choice(offered, alone: .picture, asked: true, writes: false) == .leave)
    let taken = BringRule.choice(
      for: offered,
      alone: .picture,
      asked: true,
      writes: true,
      sinceLetGo: .seconds(1),
      taken: true
    )
    #expect(taken == .leave)
  }

  @Test("a let go nobody asked for keeps asking before files on a device that asks before files")
  func notAskedAsks() throws {
    #expect(Self.choice(try Self.offered(1), alone: .picture, asked: false) == .ask)
    #expect(Self.choice(try Self.offered((32 << 20) + 1), alone: .anything, asked: false) == .ask)
  }

  @Test("on a phone holding the other Mac, a picture or one picture file comes with no let go, other files wait")
  func asMade() throws {
    func choice(_ offered: FilesOffered, alone: BringAlone = .picture, writes: Bool = true) -> BringRule.Choice {
      BringRule.choice(
        for: offered,
        alone: alone,
        asked: false,
        writes: writes,
        holding: true,
        sinceLetGo: nil,
        taken: false
      )
    }
    #expect(choice(try Self.offered(1, picture: true)) == .bring)
    #expect(choice(try Self.file("Shot.png")) == .bring)
    #expect(choice(try Self.file("report.pdf")) == .ask)
    #expect(choice(try Self.file("Shot.png", bytes: BringRule.most + 1)) == .ask)
    #expect(choice(try Self.offered(1, picture: true), writes: false) == .leave)
    // A Mac takes nothing as it is made: it waits for its let go.
    #expect(choice(try Self.offered(1, picture: true), alone: .anything) == .leave)
  }
}
