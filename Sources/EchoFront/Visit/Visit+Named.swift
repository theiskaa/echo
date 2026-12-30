import EchoModel
import EchoViewer
import EchoWire

/// What the Mac visited can open by name, for the command palette and the card of its windows.
extension Visit {
  /// The palette or the card of its windows opened, so the Mac is asked what it can open once it is controlled, or
  /// closed.
  ///
  /// - Parameter use: Which is open; nil for neither.
  package func wantNamed(_ use: NamedUse?) {
    change { $0.want(use) }
    askNamed()
  }

  /// A finger landed on Last Window, so the Mac is asked for its windows anew.
  package func askLast() {
    change { $0.askLast() }
    askNamed()
  }

  /// Last Window was pressed: its window is taken (``takeLast()``) once the Mac named them anew
  /// (``NamedThings/opensLast``). A Mac that never named any has an older Echo, which the window says.
  package func openLast() {
    guard named.namesWindows else {
      say(WindowCardWords.silent(macName))
      return
    }
    change { $0.openLast() }
    askNamed()
  }

  /// The touch on Last Window ended.
  package func leaveLast() {
    change { $0.leaveLast() }
  }

  /// The window Last Window opens, now that the Mac named them.
  ///
  /// - Returns: The window; nil where there is none behind the front one, which the window says.
  package func takeLast() -> MacWindow? {
    let window = change { $0.takeLast() }
    if window == nil {
      say(WindowCardWords.noOther(macName))
    }
    return window
  }

  /// Something the Mac named is to be opened there.
  ///
  /// - Parameters:
  ///   - thing: What.
  ///   - title: What the person saw it called.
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

  /// The Mac is asked for the picture of a window it named, which comes to the front end's
  /// ``VisitFront/windowPicture``.
  ///
  /// - Parameter wanted: The window, and the size its picture shows at.
  package func wantPicture(_ wanted: WindowPictureWanted) {
    session?.askPicture(wanted)
  }

  /// Asks the Mac what it can open, if that shows here, the Mac is controlled and it wasn't asked since.
  func askNamed() {
    if let wanted = change({ $0.due(controlled: paletteStanding == .controlling) }) {
      session?.askThings(wanted)
    }
  }

  /// The Mac answered.
  ///
  /// - Parameter heard: What it said.
  func hear(_ heard: ThingsHeard) {
    if case .picture(let ask, let window, let picture) = heard {
      front.windowPicture?(ask, window, picture)
      return
    }
    if let title = change({ $0.heard(heard) }) {
      notOpened(title)
    }
  }

  // Said each time, as the person sees nothing happen there.
  private func notOpened(_ title: String) {
    say(PaletteWords.notOpened(title, on: macName))
  }

  private var macName: String {
    state.macs(front.facts()).name.inSentence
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
