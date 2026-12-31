import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost
@testable import EchoViewer

/// What can be opened on the shared Mac by name, between the two sessions.
@Suite(.timeLimit(.minutes(1)))
struct NamedThingsAskTests {
  @Test("a viewer that asks hears what the shared Mac names, opens one of it, and hears of one that didn't open")
  func askedAndOpened() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let heard = Recorder<ThingsHeard>()
    let session = ViewerSession.sample(
      seal: TestSeal.make(),
      name: "iPhone",
      device: .iPhone,
      things: { heard.record($0) }
    )
    let things = MacThings(ask: 1, firstOf: [], apps: ["Notes"])
    let commands = MenuCommands(ask: 1, firstOf: [MenuCommand(menu: "File", title: "Save")])
    let posts = Recorder<OpenThing>()
    let (notOpened, tellNotOpened) = AsyncStream<UInt32>.makeStream()
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    report.yield(LockNotice(locked: false, number: 1))
    // Drawn before anything waits for it, as macOS may take longer to hand one over than any count of turns.
    let icon = InstalledApp.icon(of: URL(filePath: "/System/Applications/Notes.app"))
    var posting = Posting(
      post: { message in
        if case .open(let thing) = message {
          posts.record(thing)
          tellNotOpened.yield(thing.ask)
        }
      },
      locks: locks,
      finish: { report.finish() }
    )
    posting.here = ThingsHere(
      things: { _ in things },
      commands: { _ in commands },
      hurry: {},
      icon: { AppIcon(answering: $0, png: icon) },
      picture: { _ in nil },
      open: { _, _ in false }
    )
    posting.notOpened = notOpened
    let shared = posting
    let (ended, end) = AsyncStream<Closing>.makeStream()
    // Asked before the Mac let this viewer in: it goes once the Mac is known to read it.
    session.askThings(ThingsWanted(ask: 1, commands: true))
    async let watching: Void? = try? session.visitWork(on: viewer)
    async let sharing: Void? = try? Self.serve(host, posting: shared, ended: ended)
    await eventually { heard.all.count == 2 }
    #expect(heard.all == [.things(things), .commands(commands)])
    session.askIcon(AppIconWanted(ask: 1, app: 0))
    await eventually { heard.all.count == 3 }
    guard case .icon(1, 0, let icon?) = heard.all.last else {
      Issue.record("no icon came")
      return
    }
    #expect(icon.width == 72 && icon.height == 72)
    session.send(.open(OpenThing(ask: 1, what: .app, number: 0)))
    await eventually { heard.all.count == 4 }
    #expect(heard.all.last == .notOpened(ThingNotOpened(ask: 1)))
    #expect(posts.all.map(\.what) == [.app])
    end.yield(.goodbye)
    _ = await watching
    close()
    _ = await sharing
  }

  // The shared Mac's side for a viewer it knows, which may control it: let in, then its session until `ended`.
  private static func serve(_ link: Link, posting: Posting, ended: AsyncStream<Closing>) async throws(LinkError) {
    let known = Approval(begin: { true }, ask: { _ in true }, remember: { _ in })
    _ = try await Admission.admit(link, as: "work", paired: true, approval: known, pause: ManualClock.never)
    try await HostSession.run(link, posting: posting, ended: ended)
  }
}
