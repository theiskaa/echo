import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerPresenterEndingsTests {
  private let endings: [ViewerEnding] = [
    .cantReach(afterDrop: false), .cantReach(afterDrop: true), .tailscaleOff, .notApproved, .lostPairing, .stopped,
    .otherAccount, .otherKey, .otherVersion(newer: true), .otherVersion(newer: false), .cantDraw, .codesDiffer,
    .inviteSpent(used: true), .inviteSpent(used: false), .otherMacPaired, .unsaved,
  ]

  @Test("a code that ran out says to show a new one, and one another device used says to click Don't Allow there")
  func inviteSpent() {
    let ranOut = ChromeFacts.chrome(.ended(.inviteSpent(used: false)), named: "Desk").message
    #expect(ranOut?.title == ViewerWords.codeRanOut)
    #expect(ranOut?.body == ViewerWords.codeRanOutBody("Desk"))
    let used = ChromeFacts.chrome(.ended(.inviteSpent(used: true)), named: "Desk").message
    #expect(used?.title == ViewerWords.codeUsed)
    #expect(used?.body == ViewerWords.codeUsedBody("Desk"))
    // The code is good no more, so neither offers to ask again with it.
    for message in [ranOut, used] {
      #expect(message?.action == ViewerAction(title: ViewerWords.scanAgain, event: .scanAgain, isDefault: true))
      #expect(message?.secondary?.event == .close)
    }
  }

  @Test("a scanned Mac nobody answered for names both ways there, and is tried again only while its code is good")
  func scannedCantReach() {
    let good = ScannedCode(isNew: true, isGood: true)
    let over = ScannedCode(isNew: true, isGood: false)
    let message = ChromeFacts.chrome(.ended(.cantReach(afterDrop: false)), here: .iPhone, named: "Desk") {
      $0.code = good
    }.message
    #expect(message?.body == ViewerWords.scannedCantReach("Desk", here: .iPhone))
    #expect(message?.action?.event == .again)
    for ending in [ViewerEnding.cantReach(afterDrop: false), .tailscaleOff] {
      #expect(ChromeFacts.chrome(.ended(ending)) { $0.code = good }.message?.action?.event == .again)
      #expect(ChromeFacts.chrome(.ended(ending)) { $0.code = over }.message?.action?.event == .scanAgain)
      // A paired Mac opens without its code, so it is always tried again.
      let paired = ChromeFacts.chrome(.ended(ending)) { $0.code = ScannedCode(isNew: false, isGood: false) }
      #expect(paired.message?.action?.event == .again)
    }
  }

  @Test("a Mac asked with a code that didn't allow is scanned again, as asking again would bring a used code")
  func scannedNotAllowed() {
    let code = ScannedCode(isNew: true, isGood: true)
    let scanned = ChromeFacts.chrome(.ended(.notApproved), named: "Desk") { $0.code = code }.message
    #expect(scanned?.action?.event == .scanAgain)
    #expect(scanned?.body == ViewerWords.scannedNotAllowedBody("Desk"))
    let asked = ChromeFacts.chrome(.ended(.notApproved), named: "Desk").message
    #expect(asked?.action?.event == .again)
    #expect(asked?.body == ViewerWords.notAllowedBody("Desk"))
  }

  @Test("a code for a different Mac than the one paired there says to forget that Mac first, and offers Close alone")
  func otherMacPaired() {
    let shown = ChromeFacts.chrome(.ended(.otherMacPaired), named: "Desk") {
      $0.code = ScannedCode(isNew: false, isGood: false)
    }
    let message = shown.message
    #expect(message?.title == ViewerWords.codeForAnotherMac)
    #expect(message?.body == ViewerWords.codeForAnotherMacBody("Desk"))
    #expect(message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
    #expect(message?.secondary == nil)
  }

  @Test("a code is kept after a visit ended only when nobody answered, within its minute from the read")
  func codeKept() {
    for ending in [ViewerEnding.cantReach(afterDrop: false), .tailscaleOff] {
      #expect(ScannedCode.isKept(after: ending, age: .seconds(59)))
      #expect(!ScannedCode.isKept(after: ending, age: Invites.lasting))
    }
    let over: [ViewerEnding] = [
      .notApproved, .otherKey, .otherMacPaired, .inviteSpent(used: true), .inviteSpent(used: false),
      .cantReach(afterDrop: true), .stopped, .lostPairing, .codesDiffer, .cantDraw, .otherVersion(newer: true),
    ]
    for ending in over {
      #expect(!ScannedCode.isKept(after: ending, age: .zero))
    }
  }

  @Test("another Mac answering where a new Mac's code said is scanned again, and only a paired Mac is paired again")
  func scannedOtherKey() {
    let new = ChromeFacts.chrome(.ended(.otherKey), named: "Desk") { $0.code = ScannedCode(isNew: true, isGood: true) }
      .message
    #expect(new?.title == ViewerWords.anotherMacAnswered)
    #expect(new?.body == ViewerWords.anotherMacBody("Desk"))
    #expect(new?.action?.event == .scanAgain)
    #expect(new?.secondary?.event == .close)
    let paired = ChromeFacts.chrome(.ended(.otherKey)) { $0.code = ScannedCode(isNew: false, isGood: true) }.message
    #expect(paired?.secondary?.event == .pairAgain)
    #expect(paired?.action?.event == .close)
  }

  @Test("an ended visit has no toolbar button, and Esc closes it")
  func endedHasNoButton() {
    for ending in endings {
      let state = ChromeFacts.chrome(.ended(ending))
      #expect(state.trailing == nil)
      #expect(state.message?.escape == .close)
      #expect(state.message?.waiting == nil)
    }
    #expect(ChromeFacts.chrome(.connecting).message?.escape == nil)
    #expect(ChromeFacts.chrome(.waiting(SampleCode.code, matched: false)).message?.escape == nil)
  }

  @Test("every ending has a next step, drawn in the accent and pressed by Return, also where it has one button")
  func endingHasNextStep() {
    for here in [Here.mac, .iPad] {
      for ending in endings {
        #expect(
          ChromeFacts.chrome(.ended(ending), here: here).message?.action?.isDefault == true,
          "\(ending) on \(here)"
        )
      }
    }
  }

  @Test("the other Mac ending the visit offers Open Again quietly, as it may not work yet, and Return closes")
  func stopped() {
    let state = ChromeFacts.chrome(.ended(.stopped))
    #expect(state.status == ViewerWords.stoppedState)
    #expect(state.dot == .resting)
    let message = state.message
    #expect(message?.title == ViewerWords.stopped("work"))
    #expect(message?.device == ChromeFacts.there)
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.stopped, tone: .ended))
    #expect(message?.secondary == ViewerAction(title: ViewerWords.openAgain, event: .again))
    #expect(message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
  }

  @Test("no ending says session, a word no one looking at another Mac uses")
  func noSession() {
    for ending in endings {
      let message = ChromeFacts.chrome(.ended(ending)).message
      #expect([message?.title, message?.body].allSatisfy { $0?.contains("session") == false }, "\(ending)")
    }
  }

  @Test("another account in front there says so, not that the session was ended, and offers Open Again")
  func otherAccount() {
    let message = ChromeFacts.chrome(.ended(.otherAccount)).message
    #expect(message?.title == ViewerWords.otherAccount("work"))
    #expect(message?.body == ViewerWords.otherAccountBody("work"))
    #expect(message?.action == ViewerAction(title: ViewerWords.openAgain, event: .again, isDefault: true))
  }

  @Test("a Mac never reached offers Try Again; one lost after two minutes of tries says the connection was lost")
  func cantReach() {
    let never = ChromeFacts.chrome(.ended(.cantReach(afterDrop: false)))
    #expect(never.status == MacWords.cantReach)
    #expect(never.message?.title == ViewerWords.cantReach("work"))
    #expect(never.message?.badge == ViewerBadge(symbol: ViewerFigure.noSignal, tone: .ended))
    #expect(never.message?.action == ViewerAction(title: ViewerWords.tryAgain, event: .again, isDefault: true))
    let lost = ChromeFacts.chrome(.ended(.cantReach(afterDrop: true)))
    #expect(lost.status == ViewerWords.lostState)
    #expect(lost.message?.title == ViewerWords.lost("work"))
    #expect(lost.message?.body == ViewerWords.lostBody("work"))
    #expect(lost.message?.action == never.message?.action)
  }

  @Test("a dial that found nobody names Tailscale when the Mac has a route")
  func cantReachRouted() {
    let never = ChromeFacts.chrome(.ended(.cantReach(afterDrop: false)))
    #expect(never.message?.body == ViewerWords.cantReachBody("work"))
    let routed = ChromeFacts.chrome(.ended(.cantReach(afterDrop: false))) { $0.routed = true }
    #expect(routed.message?.title == never.message?.title)
    #expect(routed.message?.body == ViewerWords.cantReachRoutedBody("work"))
    let lost = ChromeFacts.chrome(.ended(.cantReach(afterDrop: true))) { $0.routed = true }
    #expect(lost.message?.body == ViewerWords.lostBody("work"))
  }

  @Test("Tailscale off here says so, and when turning it on helps")
  func tailscaleOff() {
    let never = ChromeFacts.chrome(.ended(.cantReach(afterDrop: false))) { $0.routed = true }
    let off = ChromeFacts.chrome(.ended(.tailscaleOff)) { $0.routed = true }
    #expect(off.status == never.status)
    #expect(off.message?.title == never.message?.title)
    #expect(off.message?.badge == never.message?.badge)
    #expect(off.message?.body == ViewerWords.tailscaleOffBody("work"))
    #expect(off.message?.action == never.message?.action)
  }

  @Test("a list of Macs this device couldn't save is said of this device, never as a Mac that can't be reached")
  func unsaved() {
    #expect(ViewerEnding(.pairedMacsUnsaved) == .unsaved)
    let state = ChromeFacts.chrome(.ended(.unsaved), here: .iPad)
    #expect(state.status == ViewerWords.unsavedState)
    #expect(state.message?.title == ViewerWords.unsaved("work"))
    #expect(state.message?.body == ViewerWords.unsavedBody("work", here: .iPad))
    #expect(state.message?.action == ViewerAction(title: ViewerWords.tryAgain, event: .again, isDefault: true))
  }

  @Test("a Mac that didn't allow this one offers Ask Again as the default")
  func notAllowed() {
    let state = ChromeFacts.chrome(.ended(.notApproved))
    #expect(state.status == ViewerWords.notAllowedState)
    #expect(state.message?.title == ViewerWords.notAllowed("work", here: .mac))
    #expect(state.message?.action == ViewerAction(title: ViewerWords.askAgain, event: .again, isDefault: true))
    #expect(state.message?.secondary?.event == .close)
  }

  @Test("a lost pairing asks for this Mac to be removed there, with the path to it as a help line")
  func lostPairing() {
    let message = ChromeFacts.chrome(.ended(.lostPairing)).message
    #expect(
      message?.body == "This Mac lost its pairing, and work still has the old one. Remove it there, then try again."
    )
    #expect(message?.help == ViewerWords.onMac("work"))
    let item = "Don’t Let It Open This Mac".unbroken
    #expect(message?.helpPath == "Echo Settings › Devices › menu beside \("home iMac".unbroken) › \(item)")
    #expect(message?.action == ViewerAction(title: ViewerWords.tryAgain, event: .again, isDefault: true))
  }

  @Test("a lost pairing on an iPhone says what to do on the Mac in steps, in the order they are done, then pairs again")
  func lostPairingSteps() {
    let message = ChromeFacts.chrome(.ended(.lostPairing), here: .iPhone).message
    #expect(message?.title == "Pair with work again")
    #expect(
      message?.steps.map { String($0.characters) } == [
        "On work, open Echo Settings, then Devices.",
        "Click ··· beside home iMac, then Don’t Let It Open This Mac.", "Come back here and pair.",
      ]
    )
    #expect(message?.action == ViewerAction(title: "Pair Again", event: .again, isDefault: true))
    #expect(message?.help == nil)
  }

  @Test("a Mac with another key cautions in orange, and Close, not Pair Again…, is the default")
  func otherKey() {
    let state = ChromeFacts.chrome(.ended(.otherKey))
    #expect(state.dot == .waiting)
    let message = state.message
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.caution, tone: .waiting))
    #expect(message?.secondary == ViewerAction(title: ViewerWords.pairAgain, event: .pairAgain))
    #expect(message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
    #expect(message?.help == nil)
    let failed = ChromeFacts.chrome(.ended(.otherKey)) { $0.pairAgainFailed = LinkError.pairedMacsUnsaved.description }
    #expect(failed.message?.help == LinkError.pairedMacsUnsaved.description)
  }

  @Test("a newer Echo there draws this Mac and offers the download; an older one draws that Mac and offers Try Again")
  func otherVersion() {
    let newer = ChromeFacts.chrome(.ended(.otherVersion(newer: true)))
    #expect(newer.status == ViewerWords.needsUpdateState)
    #expect(newer.message?.title == ViewerWords.newerThere("work", here: .mac))
    #expect(newer.message?.device == ChromeFacts.here)
    #expect(
      newer.message?.action == ViewerAction(title: ViewerWords.getUpdate(.mac), event: .download, isDefault: true)
    )
    let older = ChromeFacts.chrome(.ended(.otherVersion(newer: false)))
    #expect(older.status == ViewerWords.otherVersionState)
    #expect(older.message?.title == ViewerWords.olderThere("work"))
    #expect(older.message?.device == ChromeFacts.there)
    #expect(older.message?.action == ViewerAction(title: ViewerWords.tryAgain, event: .again, isDefault: true))
  }

  @Test("on an iPad, each sentence that names this device names this iPad, and a newer Echo there offers TestFlight")
  func onAnIPad() {
    let comparing = ChromeFacts.chrome(.waiting(SampleCode.code, matched: false), here: .iPad)
    #expect(comparing.status == ViewerWords.comparingState)
    let code = comparing.message
    #expect(code?.title == ViewerWords.checkCode("work"))
    #expect(code?.body == ViewerWords.checkCodeBody("work", here: .iPad))
    #expect(
      ChromeFacts.chrome(.ended(.notApproved), here: .iPad).message?.title
        == ViewerWords.notAllowed("work", here: .iPad)
    )
    let newer = ChromeFacts.chrome(.ended(.otherVersion(newer: true)), here: .iPad).message
    #expect(newer?.body == ViewerWords.newerThereBody("work", here: .iPad))
    #expect(newer?.action == ViewerAction(title: "Open TestFlight", event: .download, isDefault: true))
    #expect(newer?.device == MacIcon.iPad.symbol)
    let older = ChromeFacts.chrome(.ended(.otherVersion(newer: false)), here: .iPad).message
    #expect(older?.body == ViewerWords.olderThereBody("work", here: .iPad))
    #expect(ChromeFacts.chrome(.ended(.cantDraw), here: .iPad).message?.title == ViewerWords.cantDrawTitle(.iPad))
    #expect(
      ChromeFacts.chrome(.ended(.codesDiffer), here: .iPad).message?.body
        == ViewerWords.codesDifferBody("work", here: .iPad)
    )
    var failed = Watching.sample()
    failed.couldntDecode()
    let undecoded = ChromeFacts.chrome(.connected(failed), here: .iPad).message
    #expect(undecoded?.title == ViewerWords.cantDecode("work", here: .iPad))
    #expect(undecoded?.help == ViewerWords.cantDecodeHelp(.iPad))
    let differs = { (words: (Here) -> String) in words(.mac) != words(.iPad) }
    #expect(differs { ViewerWords.checkCodeBody("work", here: $0) })
    #expect(differs { ViewerWords.notAllowed("work", here: $0) })
    #expect(differs { ViewerWords.newerThereBody("work", here: $0) })
    #expect(differs { ViewerWords.olderThereBody("work", here: $0) })
    #expect(differs(ViewerWords.cantDrawTitle))
    #expect(differs { ViewerWords.codesDifferBody("work", here: $0) })
    #expect(differs { ViewerWords.cantDecode("work", here: $0) })
    #expect(differs(ViewerWords.cantDecodeHelp))
  }

  @Test("a Mac this one can't draw offers Close only")
  func cantDraw() {
    let message = ChromeFacts.chrome(.ended(.cantDraw)).message
    #expect(message?.title == ViewerWords.cantDrawTitle(.mac))
    #expect(message?.device == ChromeFacts.here)
    #expect(message?.secondary == nil)
    #expect(message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
  }

  @Test("codes that didn't match say nothing was shared, with Close as the default")
  func codesDiffer() {
    let state = ChromeFacts.chrome(.ended(.codesDiffer))
    #expect(state.status == ViewerWords.codesDifferState)
    #expect(state.message?.title == ViewerWords.nothingShared)
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.differ, tone: .ended))
    #expect(state.message?.secondary == ViewerAction(title: ViewerWords.tryAgain, event: .again))
    #expect(state.message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
  }

  @Test("a declined Mac is not allowed; a lost pairing is its own ending; the rest, an unasked end too, can't reach it")
  func ending() {
    #expect(ViewerEnding(.forgotten("work")) == .lostPairing)
    #expect(ViewerEnding(.declined("work")) == .notApproved)
    #expect(ViewerEnding(.refused("work")) == .cantReach(afterDrop: false))
    #expect(ViewerEnding(.otherVersion(newer: true)) == .otherVersion(newer: true))
    #expect(ViewerEnding(.otherVersion(newer: false)) == .otherVersion(newer: false))
    #expect(ViewerEnding(.unreachable("work")) == .cantReach(afterDrop: false))
    #expect(ViewerEnding(.closed) == .cantReach(afterDrop: false))
  }
}
