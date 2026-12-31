import EchoModel
import EchoViewer

/// How a visit ended: the header's state, and on the card why, with what to do next.
extension ViewerPresenter {
  /// What an ended visit says.
  static func ended(_ ending: ViewerEnding, _ facts: ChromeFacts) -> Said {
    switch ending {
    case .stopped: stopped(facts)
    case .otherAccount: otherAccount(facts)
    case .cantReach(let afterDrop): cantReach(afterDrop: afterDrop, facts)
    case .tailscaleOff: tailscaleOff(facts)
    case .unsaved: unsaved(facts)
    case .notApproved: notApproved(facts)
    case .lostPairing: lostPairing(facts)
    case .otherKey where facts.code?.isNew == true: anotherMacAnswered(facts)
    case .otherKey: otherKey(facts)
    case .otherVersion(newer: true): newerThere(facts)
    case .otherVersion(newer: false): olderThere(facts)
    case .cantDraw: cantDraw(facts)
    case .otherMacPaired: otherMacPaired(facts)
    case .inviteSpent(let used): inviteSpent(used: used, facts)
    case .codesDiffer: codesDiffer(facts)
    }
  }

  private static let scanAgain = next(ViewerWords.scanAgain, .scanAgain)

  // A Mac known only by its code is dialled again with it while the code is good; after that only a new code helps.
  private static func dialAgain(_ facts: ChromeFacts) -> ViewerAction {
    facts.code.map { $0.isNew && !$0.isGood } == true ? scanAgain : next(ViewerWords.tryAgain, .again)
  }

  // Open Again is quiet: after a Stop it is turned away for a while, and a Stop can't be told from another end there.
  private static func stopped(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.stopped),
      title: ViewerWords.stopped(facts.name),
      body: ViewerWords.stoppedBody,
      secondary: ViewerAction(title: ViewerWords.openAgain, event: .again),
      action: next(ViewerWords.close, .close)
    )
    return Said(status: ViewerWords.stoppedState, message: message)
  }

  private static func otherAccount(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.otherAccount),
      title: ViewerWords.otherAccount(facts.name),
      body: ViewerWords.otherAccountBody(facts.name),
      secondary: close,
      action: next(ViewerWords.openAgain, .again)
    )
    return Said(status: ViewerWords.stoppedState, message: message)
  }

  private static func cantReach(afterDrop: Bool, _ facts: ChromeFacts) -> Said {
    let name = facts.name
    // Where nothing ever answered: at a name typed, the name itself may be wrong.
    let never =
      if facts.code?.isNew == true {
        ViewerWords.scannedCantReach(name, here: facts.here)
      } else if facts.typed {
        ViewerWords.typedCantReach
      } else if facts.routed {
        ViewerWords.cantReachRoutedBody(name)
      } else {
        ViewerWords.cantReachBody(name)
      }
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.noSignal),
      title: afterDrop ? ViewerWords.lost(name) : ViewerWords.cantReach(name),
      body: afterDrop ? ViewerWords.lostBody(name) : never,
      secondary: close,
      action: dialAgain(facts)
    )
    return Said(status: afterDrop ? ViewerWords.lostState : MacWords.cantReach, message: message)
  }

  private static func tailscaleOff(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.noSignal),
      title: ViewerWords.cantReach(facts.name),
      body: ViewerWords.tailscaleOffBody(facts.name),
      secondary: close,
      action: dialAgain(facts)
    )
    return Said(status: MacWords.cantReach, message: message)
  }

  private static func unsaved(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.hereFigure,
      badge: grey(ViewerFigure.failed),
      title: ViewerWords.unsaved(facts.name),
      body: ViewerWords.unsavedBody(facts.name, here: facts.here),
      secondary: close,
      action: dialAgain(facts)
    )
    return Said(status: ViewerWords.unsavedState, message: message)
  }

  private static func notApproved(_ facts: ChromeFacts) -> Said {
    let name = facts.name
    // The Mac was asked with the code, which is used by now: asking again takes a new one.
    let scanned = facts.code != nil
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.notAllowed),
      title: ViewerWords.notAllowed(name, here: facts.here),
      body: scanned ? ViewerWords.scannedNotAllowedBody(name) : ViewerWords.notAllowedBody(name),
      secondary: close,
      action: scanned ? scanAgain : next(ViewerWords.askAgain, .again)
    )
    return Said(status: ViewerWords.notAllowedState, message: message)
  }

  private static func lostPairing(_ facts: ChromeFacts) -> Said {
    let thisDevice = facts.macs.thisDevice.inSentence
    guard !facts.here.isTapped else {
      let message = ViewerMessage(
        device: facts.otherFigure,
        title: ViewerWords.pairWithAgain(facts.name),
        body: ViewerWords.oldPairingBody(facts.name),
        steps: ViewerWords.forgetSteps(facts.name, thisDevice),
        secondary: close,
        action: next(ViewerWords.pairAgainNow, .again)
      )
      return Said(status: ViewerWords.lostPairingState, message: message)
    }
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.unpaired),
      title: ViewerWords.lostPairing(facts.name),
      body: ViewerWords.lostPairingBody(facts.name),
      secondary: close,
      action: next(ViewerWords.tryAgain, .again),
      help: ViewerWords.onMac(facts.name),
      helpPath: ViewerWords.forgetPath(thisDevice)
    )
    return Said(status: ViewerWords.lostPairingState, message: message)
  }

  // The dial took only the key in the code, so whoever answered isn't the Mac whose screen was scanned.
  private static func anotherMacAnswered(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.caution),
      title: ViewerWords.anotherMacAnswered,
      body: ViewerWords.anotherMacBody(facts.name),
      secondary: close,
      action: scanAgain
    )
    return Said(status: MacWords.cantReach, message: message)
  }

  // Take care: Return closes, so pairing with a Mac that may not be this one's is always a choice.
  private static func otherKey(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: orange(ViewerFigure.caution),
      title: ViewerWords.otherKey(facts.name),
      body: ViewerWords.otherKeyBody,
      secondary: ViewerAction(title: ViewerWords.pairAgain, event: .pairAgain),
      action: next(ViewerWords.close, .close),
      help: facts.pairAgainFailed
    )
    return Said(status: ViewerWords.otherKeyState, dot: .waiting, message: message)
  }

  private static func newerThere(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.hereFigure,
      badge: grey(ViewerFigure.download),
      title: ViewerWords.newerThere(facts.name, here: facts.here),
      body: ViewerWords.newerThereBody(facts.name, here: facts.here),
      secondary: close,
      action: next(ViewerWords.getUpdate(facts.here), .download)
    )
    return Said(status: ViewerWords.needsUpdateState, message: message)
  }

  private static func olderThere(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.download),
      title: ViewerWords.olderThere(facts.name),
      body: ViewerWords.olderThereBody(facts.name, here: facts.here),
      secondary: close,
      action: next(ViewerWords.tryAgain, .again)
    )
    return Said(status: ViewerWords.otherVersionState, message: message)
  }

  // Nothing here can change it, so nothing offers to try again.
  private static func cantDraw(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.hereFigure,
      badge: grey(ViewerFigure.failed),
      title: ViewerWords.cantDrawTitle(facts.here),
      body: ViewerWords.cantDraw(facts.name),
      action: next(ViewerWords.close, .close)
    )
    return Said(status: ViewerWords.noPictureState, message: message)
  }

  // Close alone: a paired Mac's place is freed by the person forgetting it, never by a code or a button here.
  private static func otherMacPaired(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: orange(ViewerFigure.caution),
      title: ViewerWords.codeForAnotherMac,
      body: ViewerWords.codeForAnotherMacBody(facts.name),
      action: next(ViewerWords.close, .close)
    )
    return Said(status: ViewerWords.otherKeyState, dot: .waiting, message: message)
  }

  // The code is good no more, so nothing offers to ask again with it.
  private static func inviteSpent(used: Bool, _ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.notAllowed),
      title: used ? ViewerWords.codeUsed : ViewerWords.codeRanOut,
      body: used ? ViewerWords.codeUsedBody(facts.name) : ViewerWords.codeRanOutBody(facts.name),
      secondary: close,
      action: scanAgain
    )
    return Said(status: ViewerWords.notAllowedState, message: message)
  }

  private static func codesDiffer(_ facts: ChromeFacts) -> Said {
    let message = ViewerMessage(
      device: facts.otherFigure,
      badge: grey(ViewerFigure.differ),
      title: ViewerWords.nothingShared,
      body: ViewerWords.codesDifferBody(facts.name, here: facts.here),
      secondary: ViewerAction(title: ViewerWords.tryAgain, event: .again),
      action: next(ViewerWords.close, .close)
    )
    return Said(status: ViewerWords.codesDifferState, message: message)
  }
}
