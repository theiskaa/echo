import EchoModel
import EchoViewer
import EchoWire

/// What the Mac visited can open by name, for the command palette.
extension Visit {
  /// The palette opened, so the Mac is asked what it can open once it is controlled, or closed, so it is forgotten.
  ///
  /// - Parameter wanted: Whether the palette is open.
  package func wantNamed(_ wanted: Bool) {
    change { $0.want(wanted) }
    askNamed()
  }

  /// Something the Mac named is to be opened there.
  ///
  /// - Parameters:
  ///   - thing: What.
  ///   - title: What the palette called it.
  ///   - send: Sends it in turn with the input, and says whether it could.
  /// - Returns: Whether it went; where it didn't, the window says so.
  package func open(_ thing: MacThing, called title: String, by send: (OpenThing) -> Bool) -> Bool {
    let open = paletteStanding == .controlling ? change { $0.open(thing, called: title) } : nil
    guard let open, send(open) else {
      notOpened(title)
      return false
    }
    return true
  }

  /// A row shows something the Mac named whose icon hasn't come, so the Mac is asked for it.
  ///
  /// - Parameter thing: What the row names.
  package func wantIcon(of thing: MacThing) {
    if let wanted = named.iconWanted(for: thing) {
      session?.askIcon(wanted)
    }
  }

  /// Asks the Mac what it can open, if the palette is open, the Mac is controlled and it wasn't asked since.
  func askNamed() {
    if let ask = change({ $0.due(controlled: paletteStanding == .controlling) }) {
      session?.askThings(ask)
    }
  }

  /// The Mac answered.
  ///
  /// - Parameter heard: What it said.
  func hear(_ heard: ThingsHeard) {
    if let title = change({ $0.heard(heard) }) {
      notOpened(title)
    }
  }

  // Said each time, as the person sees nothing happen there.
  private func notOpened(_ title: String) {
    showNote(PaletteWords.notOpened(title, on: state.macs(front.facts()).name.inSentence))
    redraw()
  }

  // Published only when it changed, as every redraw asks.
  @discardableResult
  func change<Answer>(_ change: (inout NamedThings) -> Answer) -> Answer {
    var next = named
    let answer = change(&next)
    if next != named {
      named = next
    }
    return answer
  }
}
