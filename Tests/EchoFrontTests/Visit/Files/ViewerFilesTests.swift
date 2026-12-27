import EchoLink
import EchoModel
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerFilesTests {
  private func chrome(_ mode: ViewerMode, control: Notice? = nil) -> ViewerChromeState {
    ChromeFacts.window(
      .connected(.sample(control)),
      macs: VisitMacs(own: "work", id: "", thisDevice: "home iMac", looks: MacLooks(), here: .mac),
      mode: mode
    )
  }

  private func dragged(_ chrome: ViewerChromeState, _ control: ControlLeave = .allowed) -> ViewerChromeState {
    ViewerPresenter.files(chrome, FilesShown(dragging: true), control: control, here: .mac)
  }

  @Test("a drag over the picture is taken in every state exactly where input reaches the Mac")
  func dropsWhereInputReaches() {
    let base = chrome(.controlling)
    let message = ViewerMessage(title: "Stopped", body: "")
    var cases: [ViewerChromeState] = []
    for mode in [ViewerMode.watching, .controlling] {
      for hasPicture in [false, true] {
        for reconnecting in [nil, "Reconnecting"] {
          for said in [nil, message] {
            var shown = base
            (shown.mode, shown.hasPicture, shown.reconnecting, shown.message) = (mode, hasPicture, reconnecting, said)
            cases.append(shown)
          }
        }
      }
    }
    let taken = cases.map {
      ViewerPresenter.files($0, FilesShown(dragging: true), control: .allowed, here: .mac)
        .dropping
    }
    #expect(taken == cases.map(InputRoute.reaches))
    #expect(taken.filter { $0 }.count == 1)
  }

  @Test("files dragged over a picture being controlled light its edge and say where they go")
  func dragOverControlling() {
    let shown = dragged(chrome(.controlling))
    #expect(InputRoute.reaches(chrome(.controlling)))
    #expect(shown.dropping)
    #expect(shown.note == ViewerWords.dropHere("work"))
  }

  @Test("a drag while only watching isn't taken, and says to take control")
  func dragWhileWatching() {
    let shown = dragged(chrome(.watching))
    #expect(!InputRoute.reaches(chrome(.watching)))
    #expect(!shown.dropping)
    #expect(shown.note == ViewerWords.takeControlToDrop)
  }

  @Test("a drag while watching, where letting go takes control first, lights the edge and says it takes control")
  func dragTakesWhileWatching() {
    var files = FilesShown(dragging: true)
    files.takes = true
    let shown = ViewerPresenter.files(chrome(.watching), files, control: .allowed, here: .iPad)
    #expect(shown.dropping)
    #expect(shown.note == ViewerWords.dropToTake("work"))
  }

  @Test("a drag over a picture being controlled, while another display is asked for, lights no edge and says nothing")
  func dragWhileSwitching() {
    var files = FilesShown(dragging: true)
    files.placed = false
    let shown = ViewerPresenter.files(chrome(.controlling), files, control: .allowed, here: .mac)
    #expect(!shown.dropping)
    #expect(shown.note == nil)
  }

  @Test("a file that couldn't be read is said to be this device's, an iPad's or an iPhone's, never a Mac's on those")
  func couldntReadHere() {
    let unread = TransferReport(name: "report.pdf", count: 1, stage: .ended(.failed(.couldntRead)))
    let words = [Here.mac, .iPad, .iPhone].map {
      ViewerPresenter.transfer(unread, to: "work", control: .allowed, here: $0)
        .line
    }
    #expect(words == [Here.mac, .iPad, .iPhone].map { ViewerWords.couldntRead("report.pdf", here: $0) })
    #expect(Set(words).count == 3)
  }

  // The card of `count` files that ended so, on `here`.
  private func failed(
    _ end: FileEnd,
    count: Int = 1,
    purpose: FilePurpose = .dropped,
    sendsAgain: Bool = false,
    here: Here = .iPhone
  ) -> CornerCardState {
    var report = TransferReport(name: "report.pdf", count: count, stage: .ended(end), purpose: purpose)
    report.sendsAgain = sendsAgain
    return ViewerPresenter.transfer(report, to: "work", control: .allowed, here: here)
  }

  @Test("on an iPhone or iPad a file that didn't go is named first, then why, with Send Again where it may go again")
  func notSentOnADevice() {
    for here in [Here.iPhone, .iPad] {
      let card = failed(.dropped, sendsAgain: true, here: here)
      #expect(card.line == "report.pdf not sent")
      #expect(card.detail == "The connection dropped")
      #expect(card.action == "Send Again")
      #expect(card.cancel == "Close")
      #expect(card.announcement == "report.pdf not sent. The connection dropped")
    }
    #expect(failed(.notOpened, count: 3, sendsAgain: true).line == "3 items not sent")
    let pasted = failed(.dropped, purpose: .pastedFiles)
    #expect(pasted.line == "report.pdf not sent")
    #expect(pasted.action == nil)
    #expect(pasted.cancel == nil)
    #expect(failed(.refused(.noRoom), purpose: .pastedPicture).line == ViewerWords.pictureTooBig("work"))
  }

  @Test("on a Mac a file that didn't go is said in one sentence, with nothing to press")
  func notSentOnAMac() {
    #expect(!Here.mac.sendsAgain)
    let card = failed(.dropped, here: .mac)
    #expect(card.line == ViewerWords.linkDropped("report.pdf", count: 1))
    #expect(card.detail == nil)
    #expect(card.action == nil)
  }

  @Test("a drag over a Mac that lets this one only watch isn't taken, and says why")
  func dragOverWatchOnly() {
    let watchOnly = chrome(.controlling, control: .watchOnly)
    #expect(!InputRoute.reaches(watchOnly))
    #expect(dragged(watchOnly, .watchOnly).note == ViewerWords.watchOnly("work"))
  }

  @Test("the chip names one file, and counts several, with how far, room for a hundred percent, and what waits")
  func chipNames() {
    let one = TransferReport(name: "report.pdf", count: 1, stage: .sending(sent: 40, of: 100))
    let shown = ViewerPresenter.transfer(one, to: "work", control: .allowed)
    #expect(shown.line == ViewerWords.sending("report.pdf", count: 1, to: "work"))
    #expect(shown.percent == CornerCardWords.percent(40))
    #expect(shown.widestPercent == CornerCardWords.percent(100))
    #expect(shown.progress == 0.4)
    #expect(shown.cancel == ViewerWords.cancelTransfer)
    let many = TransferReport(name: "a", count: 12, stage: .sending(sent: 0, of: 9), waiting: 1)
    let several = ViewerPresenter.transfer(many, to: "work", control: .allowed)
    #expect(several.line == ViewerWords.sending("a", count: 12, to: "work"))
    #expect(several.detail == ViewerWords.moreAfter(1))
  }

  @Test("on iOS, where the bar names the Mac right above, a transfer going there names only what goes")
  func sendingWithoutTheName() {
    let one = TransferReport(name: "report.pdf", count: 1, stage: .sending(sent: 40, of: 100), waiting: 2)
    for here in [Here.iPad, .iPhone] {
      let shown = ViewerPresenter.transfer(one, to: "work", control: .allowed, here: here)
      #expect(shown.line == "Sending report.pdf")
      #expect(shown.detail == "2 more after it")
      #expect(ViewerWords.sending("report.pdf", count: 3, to: "work", here: here) == "Sending 3 items")
    }
  }

  @Test("a transfer waiting for the connection says so, holds its bar where it stood, and may be cancelled")
  func waitingForConnection() {
    let waiting = TransferReport(name: "report.pdf", count: 1, stage: .paused(sent: 40, of: 100))
    let shown = ViewerPresenter.transfer(waiting, to: "work", control: .allowed)
    #expect(shown.line == ViewerWords.waitingForConnection)
    #expect(shown.progress == 0.4 && shown.percent == CornerCardWords.percent(40))
    #expect(shown.cancel == ViewerWords.cancelTransfer)
  }

  @Test("cancel shows only while cancelling still changes anything")
  func cancelOnlyWhileItCounts() {
    let handed = TransferReport(name: "a", count: 1, stage: .sending(sent: 9, of: 9))
    #expect(ViewerPresenter.transfer(handed, to: "work", control: .allowed).cancel == nil)
  }

  @Test("the end says what an app never handed over wasn't sent, beside links left out")
  func missedSaid() {
    let report = TransferReport(
      name: "a.jpg",
      count: 3,
      stage: .ended(.landed(FileLanding(outcome: .saved, name: "a.jpg"))),
      linksLeftOut: 3,
      missed: 1
    )
    let card = ViewerPresenter.transfer(report, to: "work", control: .allowed)
    #expect(card.detail == ViewerWords.missed(1) + " " + ViewerWords.linksLeftOut(3))
  }

  @Test("the end says dropped, saved in that folder, or shown in Finder with what to do, never Downloads")
  func endings() {
    func ended(_ outcome: FileOutcome, count: Int = 1, links: Int = 0) -> CornerCardState {
      let landing = FileLanding(outcome: outcome, name: "report 2.pdf")
      let report = TransferReport(
        name: "report.pdf",
        count: count,
        stage: .ended(.landed(landing)),
        linksLeftOut: links
      )
      return ViewerPresenter.transfer(report, to: "work", control: .allowed)
    }
    #expect(ended(.dropped).line == ViewerWords.dropped("report 2.pdf", count: 1, on: "work"))
    #expect(ended(.dropped).mark == .done)
    #expect(ended(.saved, links: 3).line == ViewerWords.saved("report 2.pdf", count: 1, on: "work"))
    #expect(ended(.saved, links: 3).detail == ViewerWords.linksLeftOut(3))
    #expect(ended(.shown, count: 2).line == ViewerWords.shown(on: "work"))
    #expect(ended(.shown, count: 2).detail == ViewerWords.keepShown("report 2.pdf", count: 2))
    // One of the two may be saved: Finder shows only what isn't.
    #expect(ended(.shown, count: 2).detail?.contains("2") == false)
    #expect(ended(.shown).mark == .problem)
    let saved = ended(.saved).line
    #expect(!saved.contains("Downloads"))
  }

  @Test("files kept say they are in Downloads/Echo there, and files asked to be kept that a Mac placed say to update")
  func keptEndings() {
    func ended(_ outcome: FileOutcome, as purpose: FilePurpose, asked: Bool = true) -> CornerCardState {
      let landing = FileLanding(outcome: outcome, name: "report 2.pdf")
      var report = TransferReport(name: "report.pdf", count: 1, stage: .ended(.landed(landing)), purpose: purpose)
      report.keepAsked = asked
      return ViewerPresenter.transfer(report, to: "work", control: .allowed)
    }
    #expect(ended(.saved, as: .kept).line == ViewerWords.keptThere("report 2.pdf", count: 1, on: "work"))
    #expect(ended(.saved, as: .kept).detail == nil)
    #expect(ended(.saved, as: .kept).mark == .done)
    #expect(ended(.dropped, as: .dropped).line == ViewerWords.dropped("report 2.pdf", count: 1, on: "work"))
    #expect(ended(.dropped, as: .dropped).detail == ViewerWords.updateToKeep("work"))
    #expect(ended(.onClipboard, as: .pastedFiles).detail == ViewerWords.updateToKeep("work"))
    #expect(ended(.dropped, as: .dropped, asked: false).detail == nil)
    #expect(ended(.shown, as: .kept).detail == ViewerWords.keptShown)
    let fellBack = ViewerWords.keepShown("report 2.pdf", count: 1) + " " + ViewerWords.updateToKeep("work")
    #expect(ended(.shown, as: .dropped).detail == fellBack)
    #expect(ended(.shown, as: .dropped, asked: false).detail == ViewerWords.keepShown("report 2.pdf", count: 1))
  }

  @Test("an end that isn't a landing says why, in the other Mac's words where it refused")
  func whyNot() {
    func ended(_ end: FileEnd, bytes: UInt64 = 0) -> String {
      var report = TransferReport(name: "report.pdf", count: 1, stage: .ended(end))
      report.bytes = bytes
      return ViewerPresenter.transfer(report, to: "work", control: .allowed).line
    }
    #expect(ended(.failed(.cancelled)) == "Cancelled.")
    #expect(ended(.refused(.locked)) == ViewerWords.lockedThere("work"))
    #expect(ended(.refused(.noRoom), bytes: 12_000_000_000) == ViewerWords.noRoom("work", for: "12 GB"))
    #expect(ended(.dropped) == ViewerWords.linkDropped("report.pdf", count: 1))
    #expect(ended(.failed(.couldntRead)) == ViewerWords.couldntRead("report.pdf"))
    #expect(ended(.refused(.tooManyItems)) == ViewerWords.tooMany)
    let refused = ViewerPresenter.transfer(
      TransferReport(name: "a", count: 1, stage: .ended(.dropped)),
      to: "work",
      control: .allowed
    )
    #expect(refused.lineLimit == nil)
    #expect(refused.mark == .problem)
  }

  @Test("a save that failed on the other Mac among several items names none of them, and says nothing of what stayed")
  func couldntSaveOneOfManyThere() {
    func ended(_ failure: FileFailure, count: Int) -> String {
      let report = TransferReport(name: "a.txt", count: count, stage: .ended(.failed(failure)))
      return ViewerPresenter.transfer(report, to: "work", control: .allowed).line
    }
    #expect(ended(.couldntWrite, count: 3) == "work couldn't save all of the files.")
    #expect(ended(.noRoom, count: 3) == "work couldn't save all of the files.")
    #expect(ended(.couldntWrite, count: 1) == "work couldn't save a.txt.")
  }

  @Test("a paste that failed on the other Mac says it wasn't pasted, as its files may all be saved there")
  func couldntPaste() {
    func ended(_ failure: FileFailure, count: Int, as purpose: FilePurpose) -> String {
      let report = TransferReport(name: "a.txt", count: count, stage: .ended(.failed(failure)), purpose: purpose)
      return ViewerPresenter.transfer(report, to: "work", control: .allowed).line
    }
    #expect(ended(.couldntWrite, count: 2, as: .pastedFiles) == "work couldn't paste the files.")
    #expect(ended(.noRoom, count: 2, as: .pastedFiles) == "work couldn't paste the files.")
    #expect(ended(.couldntWrite, count: 1, as: .pastedFiles) == "work couldn't paste a.txt.")
    #expect(ended(.couldntWrite, count: 1, as: .pastedPicture) == "work couldn't paste the picture.")
  }

  @Test("a transfer's chip shows only with the picture, never over a message")
  func onlyWithPicture() {
    var locked = chrome(.controlling, control: .locked)
    let report = TransferReport(name: "a", count: 1, stage: .reading)
    locked = ViewerPresenter.files(locked, FilesShown(transfer: report), control: .allowed, here: .mac)
    #expect(locked.transfer == nil)
    let getting = FilesShown(getting: "IMG.heic")
    let shown = ViewerPresenter.files(chrome(.controlling), getting, control: .allowed, here: .mac)
    #expect(shown.transfer?.line == ViewerWords.getting("IMG.heic"))
  }

  @Test("a paste shows as it goes, and says it was pasted there once the other Mac pasted it")
  func pasteChip() {
    let landed = FileEnd.landed(FileLanding(outcome: .onClipboard, name: "Picture.png"))
    let going = TransferReport(name: "Picture.png", count: 1, stage: .reading, purpose: .pastedPicture)
    let shown = ViewerPresenter.files(chrome(.controlling), FilesShown(transfer: going), control: .allowed, here: .mac)
    #expect(shown.transfer != nil)
    let pasted = TransferReport(name: "Picture.png", count: 1, stage: .ended(landed), purpose: .pastedPicture)
    #expect(ViewerPresenter.transfer(pasted, to: "work", control: .allowed).line == ViewerWords.pastedThere("work"))
  }

  @Test("a paste that didn't land shows why at once; a picture too big for the clipboard there says so")
  func pasteMissed() {
    let picture = TransferReport(
      name: "Picture.png",
      count: 1,
      stage: .ended(.refused(.noRoom)),
      purpose: .pastedPicture
    )
    #expect(ViewerPresenter.transfer(picture, to: "work", control: .allowed).line == ViewerWords.pictureTooBig("work"))
  }

  @Test("of several files that didn't go, the card says how many, never only the first one's name")
  func severalNotSent() {
    func ended(_ end: FileEnd, count: Int = 3) -> String {
      failed(end, count: count, here: .mac).line
    }
    #expect(ended(.dropped) == "The connection dropped. 3 items weren't sent.")
    #expect(ended(.cut) == "The connection dropped. 3 items weren't sent.")
    #expect(ended(.notOpened) == "work didn't answer in time. 3 items weren't sent.")
    #expect(ended(.unanswered) == "work didn't say what became of 3 items. They may be there.")
    #expect(ended(.displayChanged) == "Another display came on screen, so 3 items weren't dropped. Drop them again.")
    #expect(ended(.failed(.badEntry)) == "3 items couldn't be sent to work. Nothing was left there.")
    #expect(ended(.dropped, count: 1) == "The connection dropped. report.pdf wasn't sent.")
  }
}
