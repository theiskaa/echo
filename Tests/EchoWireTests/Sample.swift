import EchoWire
import Foundation
import Testing

/// One message and the fixture file it must be, for any lane.
struct Sample: Sendable, CustomTestStringConvertible {
  static let all: [Sample] = [
    Sample("control-hello") { ControlMessage.hello(Hello(name: "Studio’s MacBook", device: .mac)) },
    Sample("control-welcome") { ControlMessage.welcome(Welcome(name: "Studio’s iMac", paired: true)) },
    Sample("control-pair-commit") { ControlMessage.pairCommit(PairCommit(commitment: bytes(0))) },
    Sample("control-pair-value") { ControlMessage.pairValue(PairValue(value: bytes(32))) },
    Sample("control-pair-reveal") { ControlMessage.pairReveal(PairReveal(value: bytes(64))) },
    Sample("control-pair-result") { ControlMessage.pairResult(PairResult(allowed: true)) },
    Sample("control-displays") {
      ControlMessage.displays(
        Displays(firstOf: [
          DisplayInfo(
            id: 1,
            name: "Built-in Retina Display",
            pixelWidth: 3456,
            pixelHeight: 2234,
            pointWidth: 1728,
            pointHeight: 1117
          ),
          DisplayInfo(
            id: 2,
            name: "Studio Display",
            pixelWidth: 5120,
            pixelHeight: 2880,
            pointWidth: 2560,
            pointHeight: 1440
          ),
        ])
      )
    },
    Sample("control-viewport") {
      let middle = try #require(Region(x: 16384, y: 16384, width: 32768, height: 32768))
      return ControlMessage.viewport(Viewport(display: 1, width: 1179, height: 2556, region: middle, ask: 3))
    },
    Sample("control-stream-started") {
      ControlMessage.streamStarted(
        StreamStarted(generation: 7, display: 1, width: 3024, height: 1964, answers: 3, place: 2)
      )
    },
    Sample("control-key-frame-request") { ControlMessage.keyFrameRequest(KeyFrameRequest(generation: 7)) },
    Sample("control-notice") { ControlMessage.notice(.locked) },
    Sample("control-files-offered") {
      ControlMessage.filesOffered(
        try #require(FilesOffered(id: 7, purpose: .pastedFiles, items: 3, bytes: 5_000_000_123, name: "report.pdf"))
      )
    },
    Sample("control-drag-offered") {
      let file = try #require(DragItem(.file, named: "report.pdf"))
      let folder = try #require(DragItem(.folder, named: "Photos"))
      return ControlMessage.dragOffered(try #require(DragOffered(id: 8, items: [file, folder])))
    },
    Sample("control-pointer-shape") { ControlMessage.pointerShape(.iBeam) },
    Sample("control-routes") {
      let name = try #require(TailnetRoute(.name, bytes: Array("studio.tail1234.ts.net".utf8)))
      let ipv4 = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
      let ipv6 = try #require(
        TailnetRoute(
          .ipv6,
          bytes: [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0] + Array(repeating: 0, count: 8) + [0x12, 0x34]
        )
      )
      return ControlMessage.routes(Routes(firstOf: [name, ipv4, ipv6]))
    },
    Sample("control-frame-cap") { ControlMessage.frameCap(.thirty) },
    Sample("control-beat") { ControlMessage.beat(try #require(Beat(every: 1_000))) },
    Sample("control-focus") {
      let window = try #require(Region(x: 4096, y: 8192, width: 32768, height: 32768))
      let caret = try #require(Region(x: 16384, y: 20000, width: 64, height: 512))
      return ControlMessage.focus(Focus(window: window, caret: caret, field: .text, turn: 7))
    },
    Sample("control-focus-wanted") { ControlMessage.focusWanted(FocusWanted(true)) },
    Sample("control-action-off") { ControlMessage.actionOff(ActionOff(.notificationCenter)) },
    Sample("control-pair-invite") { ControlMessage.pairInvite(PairInvite(proof: bytes(96))) },
    Sample("control-invite-spent") { ControlMessage.inviteSpent(.used) },
    Sample("control-tailnet-wanted") { ControlMessage.tailnetWanted(TailnetWanted()) },
    Sample("control-tailnet-macs") {
      let ipv4 = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 104]))
      let ipv6 = try #require(
        TailnetRoute(.ipv6, bytes: [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0, 0, 0, 0, 0, 0, 0, 0, 0, 0x56, 0x78])
      )
      let office = try #require(TailnetMac(name: "Office", route: ipv4))
      let studio = try #require(TailnetMac(name: "studio-2", route: ipv6))
      return ControlMessage.tailnetMacs(TailnetMacs(firstOf: [office, studio]))
    },
    Sample("control-key-repeat-pace") {
      ControlMessage.keyRepeatPace(
        try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
      )
    },
    Sample("control-key-repeat-wanted") { ControlMessage.keyRepeatWanted(KeyRepeatWanted()) },
    Sample("control-keeps-sent-files") { ControlMessage.keepsSentFiles(KeepsSentFiles()) },
    Sample("control-keeps-sent-files-wanted") { ControlMessage.keepsSentFilesWanted(KeepsSentFilesWanted()) },
    Sample("control-nothing-copied") { ControlMessage.nothingCopied(NothingCopied(heard: 3)) },
    Sample("control-may-unlock") { ControlMessage.mayUnlock(MayUnlock(allowed: true)) },
    Sample("control-lid") { ControlMessage.lid(Lid(closed: true)) },
    Sample("control-types-late") { ControlMessage.typesLate(TypesLate()) },
    Sample("control-other-account") { ControlMessage.otherAccount(OtherAccount()) },
    Sample("control-app-icon-wanted") { ControlMessage.appIconWanted(AppIconWanted(ask: 4, app: 258)) },
    Sample("control-app-icon") {
      ControlMessage.appIcon(AppIcon(answering: AppIconWanted(ask: 4, app: 258), png: Data([1, 2, 3])))
    },
    Sample("control-window-picture-wanted") {
      ControlMessage.windowPictureWanted(WindowPictureWanted(ask: 4, window: 77, width: 520, height: 280))
    },
    Sample("control-window-placed") {
      let place = try #require(Region(x: 6_553, y: 0, width: 32_768, height: 65_535))
      return ControlMessage.windowPlaced(WindowPlaced(window: 77, display: 2, place: place))
    },
    Sample("control-window-picture") {
      let wanted = WindowPictureWanted(ask: 4, window: 77, width: 520, height: 280)
      return ControlMessage.windowPicture(WindowPicture(answering: wanted, jpeg: Data([1, 2, 3])))
    },
    Sample("control-things-wanted") { ControlMessage.thingsWanted(ThingsWanted(ask: 4, commands: true)) },
    Sample("control-things") {
      let place = try #require(Region(x: 6_553, y: 0, width: 32_768, height: 65_535))
      let window = MacWindow(id: 77, display: 2, place: place, app: "Numbers", title: "Budget — März")
      return ControlMessage.things(MacThings(ask: 4, firstOf: [window], apps: ["Numbers", "Safari"]))
    },
    Sample("control-commands") {
      let export = MenuCommand(menu: "File › Export To", title: "PDF…")
      let save = MenuCommand(menu: "File", title: "Save", keys: "⌘S")
      return ControlMessage.commands(MenuCommands(ask: 4, firstOf: [export, save]))
    },
    Sample("control-thing-not-opened") {
      ControlMessage.thingNotOpened(ThingNotOpened(ask: 4))
    },
    Sample("control-sound-wanted") {
      ControlMessage.soundWanted(try #require(SoundWanted(request: 3, profile: .tailnet)))
    },
    Sample("control-sound-configured") {
      let setup = try #require(SoundSetup(epoch: 5, profile: .poorPath, cookie: Data([1, 2, 3, 4])))
      return ControlMessage.sound(try #require(SoundState(request: 3, answer: .configured(setup))))
    },
    Sample("control-sound-stopped") { ControlMessage.sound(try #require(SoundState(request: 3, answer: .stopped))) },
    Sample("control-sound-asking") { ControlMessage.sound(try #require(SoundState(request: 3, answer: .asking))) },
    Sample("control-sound-ready") { ControlMessage.soundReady(try #require(SoundReady(request: 3, epoch: 5))) },
    Sample(datagram: "datagram-sound-packet") {
      try #require(
        SoundPacket(epoch: 5, run: 2, sequence: 9, firstSample: 8_000_000_000, opus: Data([0xFC, 0xFF, 0xFE]))
      )
    },
    Sample(datagram: "datagram-sound-quiet") {
      try #require(SoundPacket(epoch: 5, run: 2, sequence: 10, firstSample: 8_020_000_000, opus: Data()))
    },
    Sample("control-clock-probe") { ControlMessage.clockProbe(ClockProbe(id: 9, sent: 1_000_000_123)) },
    Sample("control-clock-reply") {
      ControlMessage.clockReply(ClockReply(id: 9, sent: 1_000_000_123, received: 2_000_000_456, replied: 2_000_000_789))
    },
    Sample("video-frame") {
      try #require(
        Frame(
          id: 42,
          generation: 7,
          flags: .keyFrame,
          qp: 22,
          capturedAt: 5_000_000_000,
          encodedAt: 5_015_500_000,
          parameterSets: [Data([1, 2, 3]), Data([4, 5])],
          units: Data([0, 0, 0, 2, 0x26, 0x01])
        )
      )
    },
    Sample("input-frame-ack") {
      InputMessage.frameAck(FrameAck(id: 42, received: 6_000_000_000))
    },
    Sample("input-key") {
      InputMessage.key(try #require(Key(code: 0x31, down: true, modifiers: [.command, .shift])))
        .stamped(7_000_000_001)
    },
    Sample("input-pointer") {
      InputMessage.pointer(try #require(Pointer(x: 32768, y: 16384, buttons: .left)))
        .stamped(7_000_000_002)
        .placed(2)
    },
    Sample("input-click") {
      InputMessage.click(try #require(Click(button: 1, down: true, count: 2, x: 100, y: 65535)))
        .stamped(7_000_000_003)
        .placed(2)
    },
    Sample("input-scroll") {
      InputMessage.scroll(Scroll(dx: -250, dy: 1200, lines: false, phase: .changed, momentum: .none))
        .stamped(7_000_000_004)
        .placed(2)
    },
    Sample("input-let-go") { InputMessage.letGo(LetGo()) },
    Sample("input-dragged-out") { InputMessage.draggedOut(DraggedOut()) },
    Sample("input-text") {
      InputMessage.text(try #require(TypedText("héllo 👋")))
        .stamped(7_000_000_005)
    },
    Sample("input-unlock") {
      InputMessage.unlock(try #require(UnlockText("hunter2 1")))
        .stamped(7_000_000_007)
    },
    Sample("input-open-thing") {
      InputMessage.open(OpenThing(ask: 4, what: .command, number: 1))
        .stamped(7_000_000_008)
    },
    Sample("input-system-action") {
      InputMessage.systemAction(SystemActionRequest(.missionControl))
        .stamped(7_000_000_006)
    },
    Sample("control-clipboard") { ControlMessage.clipboard(try #require(ClipboardText("hi é\n"))) },
    Sample("input-clipboard") { InputMessage.clipboard(try #require(ClipboardText("hi é\n"))) },
    Sample("input-paste") {
      let key = try #require(Key(code: 9, down: true, modifiers: .command))
      let text = try #require(ClipboardText("hi é\n"))
      return InputMessage.paste(try #require(PastedText(text, key: key)))
        .stamped(7_000_000_007)
    },
    Sample("file-offer") {
      FileMessage.offer(
        try #require(
          FileOffer(purpose: .dropped, x: 32768, y: 16384, items: 3, bytes: 5_000_000_123, name: "report.pdf")
        )
      )
    },
    Sample("file-offer-dragged") {
      FileMessage.offer(try #require(FileOffer(purpose: .dragged, items: 2, bytes: 4096, name: "report.pdf")))
    },
    Sample("file-offer-kept") {
      FileMessage.offer(try #require(FileOffer(purpose: .kept, items: 3, bytes: 5_000_000_123, name: "report.pdf")))
    },
    Sample("file-accept") { FileMessage.accept },
    Sample("file-refuse") { FileMessage.refuse(.noRoom) },
    Sample("file-entry-file") {
      FileMessage.entry(
        try #require(FileEntry(path: try path("project", "run.sh"), changed: changed, item: .file(size: 5, runs: true)))
      )
    },
    Sample("file-entry-folder") {
      FileMessage.entry(try #require(FileEntry(path: try path("project"), changed: changed, item: .folder)))
    },
    Sample("file-entry-link") {
      FileMessage.entry(
        try #require(
          FileEntry(
            path: try path("project", "docs", "latest"),
            changed: changed,
            item: .link(up: 1, path: try path("run.sh"))
          )
        )
      )
    },
    Sample("file-data") { FileMessage.data(try #require(FileData(Data("hello".utf8)))) },
    Sample("file-fetch") { FileMessage.fetch(try #require(FileFetch(id: 7))) },
    Sample("file-done") { FileMessage.done },
    Sample("file-landed") { FileMessage.landed(FileLanding(outcome: .opened, name: "report 2.pdf")) },
    Sample("file-failed") { FileMessage.failed(.cancelled) },
    Sample("file-credit") { FileMessage.credit(try #require(FileCredit(bytes: 65536))) },
    Sample("file-packed") {
      FileMessage.packed(try #require(FilePacked(Data("bvx-".utf8) + Data([5, 0, 0, 0]) + Data("hellobvx$".utf8))))
    },
    Sample("file-block") {
      FileMessage.block(try #require(FileBlock(method: .lzma, unpacked: 1_048_656, packed: 262_144)))
    },
    Sample("file-resume") {
      let offer = try #require(FileOffer(purpose: .pastedFiles, items: 3, bytes: 5_000_000_123, name: "report.pdf"))
      return FileMessage.resume(try #require(FileResume(offer: offer)))
    },
    Sample("file-held") {
      FileMessage.held(FileHeld(item: 2, offset: 1_048_576, digest: FileDigest(InlineArray { UInt8($0) })))
    },
    Sample("file-from") { FileMessage.from(FileFrom(offset: 1_048_576)) },
  ]

  // 2025-12-04, in seconds since 1970.
  private static let changed: UInt64 = 1_764_806_400

  let name: String
  /// The lane it goes on; nil for a datagram, which has no header.
  let lane: Lane?
  let encoded: @Sendable () throws -> Data
  let readsBack: @Sendable (UInt8, Data) throws -> Bool

  var testDescription: String {
    name
  }

  private init<Message: LaneMessage>(_ name: String, _ make: @escaping @Sendable () throws -> Message) {
    self.name = name
    lane = Message.lane
    encoded = {
      let message = try make()
      return message.encoded()
    }
    readsBack = { kind, body in try Message.decode(kind: kind, body: body) == make() }
  }

  private init(datagram name: String, _ make: @escaping @Sendable () throws -> SoundPacket) {
    self.name = name
    lane = nil
    encoded = {
      let packet = try make()
      return packet.datagram()
    }
    readsBack = { _, bytes in try SoundPacket(datagram: bytes) == make() }
  }

  private static func path(_ parts: String...) throws -> WirePath {
    try #require(WirePath(parts))
  }

  private static func bytes(_ first: UInt8) -> PairingBytes {
    PairingBytes(InlineArray { first + UInt8($0) })
  }
}
