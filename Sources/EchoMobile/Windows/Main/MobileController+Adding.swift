import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// Adding a Mac: its sheet, a code scanned there, and a name or address typed. A code opens its Mac carrying the code,
/// where the person scanned; nothing of a code is logged.
extension MobileController {
  /// Does what the person or the camera did in the sheet for adding a Mac.
  ///
  /// - Parameter event: What happened.
  func answer(_ event: ScanEvent) {
    switch event {
    case .open:
      addMac()
    case .read(let code):
      scan.read(code.text, paired: search.directory.paired)
    case .cancel:
      // Cancel while the sheet waits on the Mac just scanned withdraws the request, as the visit's own Cancel does:
      // only of a visit a scan began that its Mac hasn't let in.
      if scan.waits, let shown = visit?.shown, shown.scanned, !shown.letIn {
        send(.main(.viewer(.leave)))
      }
      scan.close()
    case .failed:
      scan.failed()
    case .interrupted(let isAway):
      scan.interrupted(isAway)
    case .otherWays:
      addMac(otherWays: true)
    case .typeName:
      scan.typeName()
    }
  }

  // Adding a Mac, in its sheet: whatever else is over the window gives way, one look begins, after any look under way
  // ends, so a Mac that turned sharing on since the last one is found nearby, and the sheet goes up, or turns where it
  // is up, to scan or with the other ways alone.
  func addMac(otherWays: Bool = false) {
    settings.close()
    clearWindow()
    lookForMacs(asked: true, afresh: true)
    if otherWays {
      scan.openOtherWays()
    } else {
      scan.open()
    }
  }

  // Opens the Mac a code is for, carrying the code. A paired Mac opens as Open opens it, its row chosen, expecting the
  // key it was paired with, so a code for another key ends saying so, with nothing dialled; it is dialled first at the
  // name the code gives, the newest word on where it is, as after a rename there, then where it is kept. Any other
  // pairs by the code where the person scanned, as a name typed does: its row is chosen if a look lists it; until one
  // does, or the Mac lets this device in and so says which it is, the visit shows on the page for adding a Mac.
  func open(_ invite: Invite, of mac: PairedMac?) {
    guard let address = mac?.address ?? invite.address else {
      return
    }
    let choiceID = ListedMac.choiceID(key: mac?.key, address: address)
    navigation.open(search.directory.listed.first { $0.choiceID == choiceID || $0.id == address })
    let dialled = invite.host ?? address
    let began = begins(from: .list) {
      visit?.connect(to: dialled, called: ScanController.name(invite, of: mac), expecting: mac?.key, invite: invite)
    }
    // The sheet waits only on a visit this scan began, told at once as the visit shows; a code for the Mac already
    // visited shows that visit, and the sheet comes down.
    if began, let shown = visit?.shown, shown.scanned {
      scan.wait(on: ScanVisit(scanned: true, letIn: shown.letIn, ended: shown.ended))
    } else {
      scan.close()
    }
  }

  // Pairs with the Mac at the name or address typed, or opens it with no code when it is a paired Mac's stored
  // address.
  func pairTyped() {
    let directory = search.directory
    guard let address = directory.address(typed: typed, hasTunnel: search.hasTunnel) else {
      return
    }
    let dial = directory.opening(address)
    let choiceID = ListedMac.choiceID(key: dial.expecting, address: address)
    navigation.open(directory.listed.first { $0.choiceID == choiceID || $0.id == address })
    scan.close()
    begins(from: .list) {
      visit?.connect(to: address, called: dial.name, expecting: dial.expecting, typed: true)
    }
  }

  // Whether the visit was to the Mac still typed in the field, and nothing answered it.
  var typedUnanswered: Bool {
    guard let shown = visit?.shown, shown.typed, shown.unanswered else {
      return false
    }
    return TypedAddress.names(typed, dialled: shown.address)
  }
}
