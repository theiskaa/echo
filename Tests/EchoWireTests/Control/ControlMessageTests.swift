import EchoWire
import Foundation
import Testing

struct ControlMessageTests {
  @Test("a kind the control lane doesn't carry is refused")
  func unknownKind() {
    #expect(throws: WireError.unknownKind(99)) {
      try ControlMessage.decode(kind: 99, body: Data())
    }
  }

  @Test(
    "a value this version doesn't define is refused",
    arguments: [
      (UInt8(6), Data([2])),
      (UInt8(11), Data([0])),
      (UInt8(15), Data([0])),
      (UInt8(15), Data([17])),
      (UInt8(21), Data([45])),
      (UInt8(23), Data([0])),
      (UInt8(23), Data([9])),
      (UInt8(24), Data([2])),
    ]
  )
  func undefinedValue(kind: UInt8, body: Data) {
    #expect(throws: WireError.unknownValue) {
      try ControlMessage.decode(kind: kind, body: body)
    }
  }

  @Test("more displays than any Mac drives are cut to the first 16, and more than 16 are refused when read")
  func tooManyDisplays() {
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 1, pixelHeight: 1, pointWidth: 1, pointHeight: 1)
    #expect(Displays(firstOf: Array(repeating: display, count: 17)).list.count == Displays.most)
    #expect(throws: WireError.unknownValue) {
      try ControlMessage.decode(kind: 7, body: Data([17]))
    }
  }

  @Test(
    "files offered have a number, copied files or a picture, never a drag, 1 to 100,000 items, and one item for a picture"
  )
  func filesOffered() throws {
    let most = FileOffer.mostItems
    #expect(FilesOffered(id: 1, purpose: .pastedFiles, items: most, bytes: 0, name: "a") != nil)
    #expect(FilesOffered(id: 1, purpose: .pastedPicture, items: 1, bytes: 0, name: "a") != nil)
    #expect(FilesOffered(id: 0, purpose: .pastedFiles, items: 1, bytes: 0, name: "a") == nil)
    #expect(FilesOffered(id: 1, purpose: .dropped, items: 1, bytes: 0, name: "a") == nil)
    #expect(FilesOffered(id: 1, purpose: .dragged, items: 1, bytes: 0, name: "a") == nil)
    #expect(FilesOffered(id: 1, purpose: .pastedFiles, items: 0, bytes: 0, name: "a") == nil)
    #expect(FilesOffered(id: 1, purpose: .pastedFiles, items: most + 1, bytes: 0, name: "a") == nil)
    #expect(FilesOffered(id: 1, purpose: .pastedPicture, items: 2, bytes: 0, name: "a") == nil)
    // The same, read: id 0, then a dropped purpose, then a drag, then a picture of two items.
    let offered = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 2, bytes: 0, name: "a"))
    let body = ControlMessage.filesOffered(offered)
      .encoded()
      .dropFirst(Framing.headerSize)
    let changes = [
      (0, UInt8(0)), (4, FilePurpose.dropped.rawValue), (4, FilePurpose.dragged.rawValue),
      (4, FilePurpose.pastedPicture.rawValue),
    ]
    for (at, value) in changes {
      var changed = Data(body)
      changed[at] = value
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: 18, body: changed)
      }
    }
  }

  @Test("only the shared Mac may offer files or a drag")
  func filesOfferedSender() throws {
    let offered = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: 0, name: "a"))
    #expect(ControlMessage.filesOffered(offered).sender == .sharedMac)
    let item = try #require(DragItem(.file, named: "a"))
    let dragged = try #require(DragOffered(id: 1, items: [item]))
    #expect(ControlMessage.dragOffered(dragged).sender == .sharedMac)
  }

  @Test("a drag offered has a number and 1 to 64 files or folders, each named as one part of a path, made or read")
  func dragOffered() throws {
    let file = try #require(DragItem(.file, named: "a"))
    for name in ["", ".", "..", "a/b"] {
      #expect(DragItem(.folder, named: name) == nil)
    }
    #expect(DragOffered(id: 1, items: Array(repeating: file, count: DragOffered.mostItems)) != nil)
    #expect(DragOffered(id: 0, items: [file]) == nil)
    #expect(DragOffered(id: 1, items: []) == nil)
    #expect(DragOffered(id: 1, items: Array(repeating: file, count: DragOffered.mostItems + 1)) == nil)
    // The same, read: id 0, then no items, then 65, then an item that is neither a file nor a folder, then one named
    // "..", then one named "a/".
    let named = try #require(DragItem(.file, named: "a."))
    let offered = try #require(DragOffered(id: 1, items: [named]))
    let body = ControlMessage.dragOffered(offered)
      .encoded()
      .dropFirst(Framing.headerSize)
    let changes = [
      (0, UInt8(0)), (4, UInt8(0)), (4, UInt8(DragOffered.mostItems + 1)), (5, UInt8(3)), (7, UInt8(ascii: ".")),
      (8, UInt8(ascii: "/")),
    ]
    for (at, value) in changes {
      var changed = Data(body)
      changed[at] = value
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: 19, body: changed)
      }
    }
  }

  @Test("a notice that files copied there couldn't be read is value 10")
  func filesUnreadable() {
    let bytes = Data([1, 0, 0, 0, 11, 10])
    let notice = ControlMessage.notice(.filesUnreadable)
    #expect(notice.encoded() == bytes)
  }

  @Test("clipboard text longer than 256 KiB is refused when read, before its bytes are")
  func clipboardTooLong() {
    let length = UInt32(ClipboardText.longest + 1)
    let shifts = [0, 8, 16, 24]
    let body = Data(shifts.map { UInt8(truncatingIfNeeded: length >> $0) })
    #expect(throws: WireError.tooLong(ClipboardText.longest + 1)) {
      try InputMessage.decode(kind: 32, body: body)
    }
    #expect(ClipboardText(String(repeating: "a", count: ClipboardText.longest + 1)) == nil)
  }

  @Test("a region of all zero is the whole display")
  func wholeDisplay() throws {
    let body = Data([1, 0, 0, 0, 2, 0, 0, 0, 2, 0, 0, 0] + Array(repeating: 0, count: 8) + [5, 0, 0, 0])
    #expect(
      try ControlMessage.decode(kind: 8, body: body) == .viewport(Viewport(display: 1, width: 2, height: 2, ask: 5))
    )
  }

  @Test("a region with a zero width or height, or past the display's far edge, can't be made or read")
  func badRegion() {
    #expect(Region(x: 0, y: 0, width: .max, height: .max) != nil)
    #expect(Region(x: 1, y: 0, width: 0, height: 1) == nil)
    #expect(Region(x: 0, y: 1, width: 1, height: 0) == nil)
    #expect(Region(x: 1, y: 0, width: .max, height: 1) == nil)
    #expect(Region(x: 0, y: 1, width: 1, height: .max) == nil)
    // x 1, y 0, width 0, height 1; then x 1, width 65,535.
    for region: [UInt8] in [[1, 0, 0, 0, 0, 0, 1, 0], [1, 0, 0, 0, 0xFF, 0xFF, 1, 0]] {
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: 22, body: Data(region + Array(repeating: 0, count: 8)))
      }
    }
  }

  @Test("a route is a host name or an address in Tailscale's own ranges, made or read")
  func routes() throws {
    let refused: [(TailnetRoute.Kind, [UInt8])] = [
      (.name, []), (.name, Array(".studio".utf8)), (.name, Array("studio.".utf8)), (.name, Array("stu dio".utf8)),
      (.name, Array("é".utf8)), (.name, Array(repeating: UInt8(ascii: "a"), count: 254)),
      (.ipv4, [192, 168, 1, 2]), (.ipv4, [100, 128, 0, 1]), (.ipv4, [100, 64, 0]),
      (.ipv6, [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE1] + Array(repeating: 0, count: 10)),
    ]
    for (kind, bytes) in refused {
      #expect(TailnetRoute(kind, bytes: bytes) == nil)
    }
    #expect(TailnetRoute(.name, bytes: Array(repeating: UInt8(ascii: "a"), count: 253)) != nil)
    #expect(TailnetRoute(.ipv4, bytes: [100, 127, 255, 255]) != nil)
    // The same, read: a name ending in a dot, an address outside the range, then a kind that isn't one.
    for route: [UInt8] in [[1, 2, UInt8(ascii: "a"), UInt8(ascii: ".")], [2, 10, 0, 0, 1], [4]] {
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: 20, body: Data([1] + route))
      }
    }
  }

  @Test("more routes than 8 are cut to the first 8, and more than 8 are refused when read")
  func tooManyRoutes() throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    #expect(Routes(firstOf: Array(repeating: route, count: 9)).list.count == Routes.most)
    #expect(throws: WireError.unknownValue) {
      try ControlMessage.decode(kind: 20, body: Data([9]))
    }
  }

  @Test("a beat under 50 or over 60,000 can't be made or read")
  func beatOutOfRange() {
    #expect(Beat(every: Beat.fastest) != nil)
    #expect(Beat(every: Beat.slowest) != nil)
    #expect(Beat(every: Beat.fastest - 1) == nil)
    #expect(Beat(every: Beat.slowest + 1) == nil)
    // The same, read: 49, then 60,001.
    for every: [UInt8] in [[49, 0], [0x61, 0xEA]] {
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: 14, body: Data(every))
      }
    }
  }

  @Test("beat is the viewer's alone")
  func beatSender() throws {
    let beat = try #require(Beat(every: 200))
    #expect(ControlMessage.beat(beat).sender == .viewer)
  }

  @Test("a focus with a field past secret, or that ends after its two regions, is refused")
  func focusField() {
    let regions = [UInt8](repeating: 0, count: 16)
    #expect(throws: WireError.unknownValue) {
      try ControlMessage.decode(kind: 22, body: Data(regions + [4, 0]))
    }
    #expect(throws: WireError.truncated) {
      try ControlMessage.decode(kind: 22, body: Data(regions))
    }
  }

  @Test(
    "only the viewer caps frames or wants focus; only the shared Mac sends routes, a pointer shape, focus, action off"
  )
  func newSenders() {
    #expect(ControlMessage.frameCap(.fifteen).sender == .viewer)
    #expect(ControlMessage.focusWanted(FocusWanted(true)).sender == .viewer)
    #expect(ControlMessage.routes(Routes(firstOf: [])).sender == .sharedMac)
    #expect(ControlMessage.pointerShape(.arrow).sender == .sharedMac)
    #expect(ControlMessage.focus(Focus(window: nil, caret: nil)).sender == .sharedMac)
    #expect(ControlMessage.actionOff(ActionOff(.apps)).sender == .sharedMac)
  }
}
