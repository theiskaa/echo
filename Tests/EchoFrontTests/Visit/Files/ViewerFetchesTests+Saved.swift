import EchoLink
import EchoModel
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

extension ViewerFetchesTests {
  private static let folder = URL(filePath: "/Documents/work 2", directoryHint: .isDirectory)

  // The chrome of a visit to "work", its picture shown, controlled, with `files` drawn in.
  private static func chrome(_ files: FilesShown, here: Here) -> ViewerChromeState {
    var watching = Watching(name: "work")
    watching.display = DisplayInfo(id: 1, name: "", pixelWidth: 1, pixelHeight: 1, pointWidth: 1, pointHeight: 1)
    watching.pictureShown = true
    let chrome = ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "work", id: "", thisDevice: "home", looks: MacLooks(), here: here),
        phase: .connected(watching),
        mode: .controlling,
        scale: .fit,
        showsStats: false,
        connectingShown: true,
        reconnectingShown: false,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: "⌘Esc",
        keysCapped: "⌘ Esc"
      )
    )
    return ViewerPresenter.files(chrome, files, control: .allowed, here: here)
  }

  @Test("one file saved on an iPhone or iPad says it is in Files, in the Mac's folder, by its saved name, with Share…")
  func savedOne() throws {
    let saved = try Self.report(.saved([Self.folder.appending(path: "a 2.mov")], saved: 1, of: 1))
    for here in [Here.iPhone, .iPad] {
      let card = Self.card(saved, here: here)
      #expect(card.line == "a 2.mov is in Files › Echo › work 2.", "\(here)")
      #expect(card.action == "Share…")
      #expect(card.cancel == nil)
      #expect(card.mark == .done)
    }
  }

  @Test("several items saved on an iPhone or iPad are counted, in the Mac's folder, with Share…")
  func savedSeveral() throws {
    let items = ["a.mov", "b.pdf", "Photos"].map { Self.folder.appending(path: $0) }
    let card = Self.card(try Self.report(.saved(items, saved: 3, of: 3)), here: .iPhone)
    #expect(card.line == "3 items are in Files › Echo › work 2.")
    #expect(card.action == "Share…")
  }

  @Test("some of the items saved on an iPhone or iPad are counted of all of them, as a problem, with Share… for those")
  func savedSome() throws {
    let items = ["a.mov", "b.pdf"].map { Self.folder.appending(path: $0) }
    let card = Self.card(try Self.report(.saved(items, saved: 2, of: 3)), here: .iPad)
    #expect(card.line == "2 of 3 items are in Files › Echo › work 2.")
    #expect(card.action == "Share…")
    #expect(card.mark == .problem)
  }

  @Test("items saved where their folder can't be told for sure are said to be in Files, unnamed, with nothing to share")
  func savedWhereUnsure() throws {
    let whole = Self.card(try Self.report(.saved([], saved: 3, of: 3)), here: .iPad)
    #expect(whole.line == "Saved in Files.")
    #expect(whole.action == nil)
    #expect(whole.mark == .done)
    let some = Self.card(try Self.report(.saved([], saved: 2, of: 3)), here: .iPhone)
    #expect(some.line == "2 of 3 items were saved in Files.")
    #expect(some.action == nil)
    #expect(some.mark == .problem)
  }

  @Test("the card's action shares files saved here, and brings files offered")
  func cardAction() throws {
    let saved = try Self.report(.saved([Self.folder.appending(path: "a.mov")], saved: 1, of: 1))
    let savedChrome = Self.chrome(FilesShown(fetch: saved), here: .iPhone)
    #expect(savedChrome.transfer?.action == "Share…")
    #expect(savedChrome.transferAction == .shareFiles)
    let asking = Self.chrome(FilesShown(fetch: try Self.report(.asking)), here: .iPhone)
    #expect(asking.transferAction == .bringFiles)
    let onMac = Self.chrome(FilesShown(fetch: try Self.report(.asking)), here: .mac)
    #expect(onMac.transferAction == .bringFiles)
  }

  @Test("files saved here are over and can no longer be cancelled")
  func savedIsOver() throws {
    let saved = try Self.report(.saved([Self.folder.appending(path: "secret.mov")], saved: 1, of: 1))
    #expect(saved.isOver)
    #expect(!saved.isCancellable)
  }
}
