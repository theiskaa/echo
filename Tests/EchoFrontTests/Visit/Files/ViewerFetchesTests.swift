import EchoLink
import EchoModel
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct ViewerFetchesTests {
  private static let offered = FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: 1_200_000_000, name: "a.mov")
  // The offer's size as this device's language writes it.
  private static let size = ByteCountFormatter.string(fromByteCount: 1_200_000_000, countStyle: .file)

  static func report(_ stage: FetchReport.Stage, picture: Bool = false) throws -> FetchReport {
    let offered = try #require(
      picture
        ? FilesOffered(id: 1, purpose: .pastedPicture, items: 1, bytes: 9, name: "Picture.png")
        : Self.offered
    )
    return FetchReport(offered, stage: stage)
  }

  static func card(
    _ report: FetchReport,
    here: Here = .mac,
    control: ControlLeave = .allowed
  ) -> CornerCardState {
    ViewerPresenter.fetch(report, from: "work", here: here, control: control)
  }

  @Test("the card says getting, with a percent, then copied")
  func getting() throws {
    let going = Self.card(try Self.report(.getting(taken: 480_000_000, of: 1_200_000_000)))
    #expect(going.line == ViewerWords.gettingFrom("a.mov", items: 1, picture: false, from: "work"))
    #expect(going.percent == CornerCardWords.percent(40))
    #expect(going.cancel == ViewerWords.cancelTransfer)
    #expect(going.mark == .going)
    let picture = Self.card(try Self.report(.getting(taken: 0, of: 9), picture: true))
    #expect(picture.line == ViewerWords.gettingFrom("Picture.png", items: 1, picture: true, from: "work"))
    let landed = FileLanding(outcome: .onClipboard, name: "a.mov")
    let done = Self.card(try Self.report(.ended(.landed(landed))))
    #expect(done.line == ViewerWords.copiedFrom("work", here: .mac))
    #expect(done.mark == .done)
  }

  @Test("a drag's card turns until its bytes are known, then counts, and says the folder it was put in")
  func dragged() throws {
    let item = try #require(DragItem(.file, named: "a.mov"))
    let drag = try #require(DragOffered(id: 2, items: [item]))
    let turning = Self.card(FetchReport(drag, counted: nil, stage: .getting(taken: 0, of: 0)))
    #expect(turning.progress == nil && turning.percent == nil && turning.cancel == ViewerWords.cancelTransfer)
    let offer = try #require(FileOffer(purpose: .dragged, items: 1, bytes: 100, name: "a.mov"))
    let counting = Self.card(FetchReport(drag, counted: offer, stage: .getting(taken: 40, of: 100)))
    #expect(counting.percent == CornerCardWords.percent(40))
    let placement = try #require(DragPlacement(folder: "Projects", first: "a.mov", placed: 1, asked: 1))
    let placed = Self.card(FetchReport(drag, counted: offer, stage: .placed(placement)))
    #expect(placed.line == ViewerWords.placed("a.mov", items: 1, in: "Projects"))
    #expect(placed.mark == .done)
  }

  @Test("a drag placed only in part says how many of the items asked for went, as a problem")
  func draggedInPart() throws {
    let items = [try #require(DragItem(.file, named: "a.mov")), try #require(DragItem(.file, named: "b.mov"))]
    let drag = try #require(DragOffered(id: 2, items: items))
    let placement = try #require(DragPlacement(folder: "Projects", first: "a.mov", placed: 1, asked: 2))
    let card = Self.card(FetchReport(drag, counted: nil, stage: .placed(placement)))
    #expect(card.line == ViewerWords.placedSome(1, of: 2, in: "Projects"))
    #expect(card.mark == .problem)
  }

  @Test("a save that failed here among several files names none of them, and says nothing of those that were kept")
  func couldntSaveOneOfMany() throws {
    let offered = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 3, bytes: 300, name: "a.mov"))
    for failure in [FileFailure.couldntWrite, .noRoom] {
      let card = Self.card(FetchReport(offered, stage: .ended(.failed(failure))), here: .iPad)
      #expect(card.line == "This iPad couldn’t save all of the files.", "\(failure)")
      #expect(card.mark == .problem)
    }
    let one = Self.card(try Self.report(.ended(.failed(.couldntWrite))))
    #expect(one.line == "This Mac couldn’t save a.mov.")
  }

  @Test("a read that failed there among several files names none of them, as the other Mac says only that one failed")
  func couldntReadOneOfMany() throws {
    let offered = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 3, bytes: 300, name: "a.mov"))
    let card = Self.card(FetchReport(offered, stage: .ended(.failed(.couldntRead))))
    #expect(card.line == ViewerWords.couldntReadOneThere("work"))
    #expect(card.lineLimit == nil)
    #expect(card.mark == .problem)
  }

  @Test("of several files that weren't brought, the card says how many, never only the first one's name")
  func severalNotBrought() throws {
    let offered = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 3, bytes: 300, name: "a.mov"))
    func ended(_ end: FileEnd) -> CornerCardState {
      Self.card(FetchReport(offered, stage: .ended(end)))
    }
    #expect(ended(.dropped).line == "The connection dropped. 3 items weren’t brought.")
    #expect(ended(.notOpened).line == "work didn’t answer in time. 3 items weren’t brought.")
    #expect(ended(.refused(.cantUseFolder)).line == "This Mac couldn’t save 3 items.")
    #expect(ended(.failed(.badEntry)).line == "3 items couldn’t be brought from work. Nothing was kept.")
    let shown = ended(.landed(FileLanding(outcome: .shown, name: "a.mov")))
    #expect(shown.detail == "You copied something else here, so the 3 items aren’t on the clipboard.")
    #expect(Self.card(try Self.report(.ended(.dropped))).line == "The connection dropped. a.mov wasn’t brought.")
  }

  @Test("an offer over the limit shows its size and Bring, with Cancel to put it away")
  func asking() throws {
    let card = Self.card(try Self.report(.asking))
    #expect(card.line == ViewerWords.bringHere("a.mov", items: 1))
    #expect(card.detail == ViewerWords.offeredSize(Self.size, on: "work"))
    #expect(card.action == ViewerWords.bring)
    #expect(card.cancel == ViewerWords.cancelTransfer)
  }

  @Test("files offered to an iPhone or iPad are said to be copied, with their size read out too, Bring and Not Now")
  func filesBroughtHere() throws {
    for here in [Here.iPhone, .iPad] {
      let card = Self.card(try Self.report(.asking), here: here)
      let size = ViewerWords.offeredSize(Self.size, on: "work")
      #expect(card.line == ViewerWords.copied("a.mov", items: 1), "\(here)")
      #expect(card.detail == size)
      #expect(card.announcement == "\(card.line). \(size)")
      #expect(card.action == ViewerWords.bring)
      #expect(card.cancel == ViewerWords.notNow)
    }
  }

  @Test("a picture waiting for Bring on a Mac is asked about by its name, as files are")
  func pictureOnAMac() throws {
    let card = Self.card(try Self.report(.asking, picture: true), here: .mac)
    #expect(card.line == ViewerWords.bringHere("Picture.png", items: 1))
  }

  @Test("a picture waiting for Bring on an iPhone is said to be copied, not named, with Bring")
  func pictureStillBrought() throws {
    let card = Self.card(try Self.report(.asking, picture: true), here: .iPhone)
    #expect(card.line == ViewerWords.pictureCopied)
    #expect(card.action == ViewerWords.bring)
  }

  @Test("each way a fetch can end has its sentence, the same only where the person does the same next")
  func endings() throws {
    let ends: [FileEnd] =
      [
        .landed(FileLanding(outcome: .onClipboard, name: "a.mov")),
        .landed(FileLanding(outcome: .shown, name: "a.mov")),
        .refused(.notAllowed), .refused(.locked), .refused(.noRoom), .refused(.gone),
        .failed(.cancelled), .failed(.couldntRead), .failed(.couldntWrite), .failed(.badEntry),
        .dropped, .notOpened,
      ]
    let lines = try ends.map { Self.card(try Self.report(.ended($0))).line }
    #expect(Set(lines).count == ends.count)
    // No folder could be made here, or nothing written: both are this Mac failing to save.
    let noFolder = Self.card(try Self.report(.ended(.refused(.cantUseFolder))))
    #expect(noFolder.line == Self.card(try Self.report(.ended(.failed(.couldntWrite)))).line)
    #expect(Self.card(try Self.report(.tooBig, picture: true)).line == ViewerWords.pictureTooBigToBring)
    let leftOff = Self.card(try Self.report(.leftOffClipboard, picture: true))
    #expect(leftOff.line == ViewerWords.copiedHereMeanwhile("Picture.png", items: 1))
    let needsAccessibility = Self.card(try Self.report(.ended(.refused(.notAllowed))), control: .needsAccessibility)
    #expect(needsAccessibility.line == ViewerWords.needsAccessibility("work"))
  }

  static func controlled(here: Here) -> ViewerChromeState {
    var watching = Watching(name: "work")
    watching.display = DisplayInfo(id: 1, name: "", pixelWidth: 1, pixelHeight: 1, pointWidth: 1, pointHeight: 1)
    watching.pictureShown = true
    return ChromeFacts.window(
      .connected(watching),
      macs: VisitMacs(own: "work", id: "", thisDevice: "home", looks: MacLooks(), here: here),
      mode: .controlling
    )
  }

  @Test("the one card shows whichever of a transfer and a fetch began last")
  func oneCard() throws {
    let chrome = Self.controlled(here: .mac)
    let transfer = TransferReport(name: "b.txt", count: 1, stage: .reading)
    let fetch = try Self.report(.asking)
    func shown(fetchFirst: Bool) -> String? {
      ViewerPresenter.files(
        chrome,
        FilesShown(transfer: transfer, fetch: fetch, fetchFirst: fetchFirst),
        control: .allowed,
        here: .mac
      )
      .transfer?
      .line
    }
    #expect(shown(fetchFirst: true) == Self.card(fetch).line)
    #expect(shown(fetchFirst: false) == ViewerWords.sending("b.txt", count: 1, to: "work"))
    // With no transfer shown, the fetch shows whichever began last; with no fetch, never.
    #expect(ViewerPresenter.showsFetch(FilesShown(fetch: fetch)))
    #expect(!ViewerPresenter.showsFetch(FilesShown(transfer: transfer, fetchFirst: true)))
  }

  @Test("a Mac's card speaks of this Mac, Finder and ⌘V, and an iPhone's or iPad's of the device itself and Files")
  func eachDeviceItsOwn() throws {
    let onClipboard = FileLanding(outcome: .onClipboard, name: "Picture.png")
    let landed = try Self.report(.ended(.landed(onClipboard)), picture: true)
    #expect(Self.card(landed, here: .mac).line == "Copied from work. Press ⌘V to paste.")
    #expect(Self.card(landed, here: .iPhone).line == "Copied from work to this iPhone’s clipboard.")
    #expect(Self.card(landed, here: .iPad).line == "Copied from work to this iPad’s clipboard.")
    let shown = try Self.report(.ended(.landed(FileLanding(outcome: .shown, name: "a.mov"))))
    #expect(Self.card(shown, here: .mac).line == "Shown in Finder")
    #expect(Self.card(shown, here: .iPhone).line == "In Files")
    let cancelled = try Self.report(.ended(.failed(.cancelled)))
    #expect(Self.card(cancelled, here: .iPad).line == "Cancelled.")
    let noFolder = try Self.report(.ended(.refused(.cantUseFolder)))
    #expect(Self.card(noFolder, here: .iPhone).line == "This iPhone couldn’t save a.mov.")
    let noRoom = try Self.report(.ended(.refused(.noRoom)))
    #expect(Self.card(noRoom, here: .mac).line == "This Mac has no room for \(Self.size). Nothing was brought.")
  }

  @Test("every way a fetch can end says the device it came to on an iPhone, never this Mac or Finder")
  func noMacWordsOnAPhone() throws {
    let ends: [FileEnd] = [
      .landed(FileLanding(outcome: .onClipboard, name: "a.mov")),
      .landed(FileLanding(outcome: .shown, name: "a.mov")),
      .refused(.noRoom), .refused(.cantUseFolder), .failed(.cancelled), .failed(.couldntWrite),
    ]
    for end in ends {
      let card = Self.card(try Self.report(.ended(end)), here: .iPhone)
      let words = card.line + (card.detail ?? "")
      #expect(!words.contains("this Mac") && !words.contains("This Mac") && !words.contains("Finder"), "\(end)")
      #expect(!words.contains("⌘V"), "\(end)")
    }
  }
}
