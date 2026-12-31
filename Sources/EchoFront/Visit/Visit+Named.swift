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
    changeNamed { $0.want(use) }
    askNamed()
  }

  /// A finger landed on Last Window, so the Mac is asked for its windows anew.
  package func askLast() {
    changeNamed { $0.askLast() }
    askNamed()
  }

  /// Last Window was pressed: its window is taken (``takeLast()``) once the Mac named them anew
  /// (``NamedThings/opensLast``). A Mac that never named any has an older Echo, which the window says.
  package func openLast() {
    guard named.namesWindows else {
      say(WindowCardWords.silent(macName))
      return
    }
    changeNamed { $0.openLast() }
    askNamed()
  }

  /// The touch on Last Window ended.
  package func leaveLast() {
    changeNamed { $0.leaveLast() }
  }

  /// The window Last Window opens, now that the Mac named them.
  ///
  /// - Returns: The window; nil where there is none behind the front one, which the window says.
  package func takeLast() -> MacWindow? {
    let window = changeNamed { $0.takeLast() }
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
    let open = paletteStanding == .controlling ? changeNamed { $0.open(thing, called: title) } : nil
    guard let open, send(open) else {
      notOpened(title)
      return false
    }
    return true
  }

  /// Something the Mac named shows whose icon hasn't come, so the Mac is asked for it.
  ///
  /// - Parameter wanted: The icon, as ``NamedThings`` says it is wanted.
  package func wantIcon(_ wanted: AppIconWanted) {
    session?.askIcon(wanted)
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
    if let wanted = changeNamed({ $0.due(controlled: paletteStanding == .controlling) }) {
      session?.askThings(wanted)
    }
  }

  /// The Mac answered.
  ///
  /// - Parameter heard: What it said.
  func hear(_ heard: ThingsHeard) {
    switch heard {
    case .picture(let ask, let window, let picture):
      front.windowPicture?(ask, window, picture)
    case .placed(let word):
      front.windowPlaced?(word)
    case .things, .commands, .icon, .notOpened:
      if let title = changeNamed({ $0.heard(heard) }) {
        front.windowPlaced?(nil)
        notOpened(title)
      }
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
  func changeNamed<Answer>(_ change: (inout NamedThings) -> Answer) -> Answer {
    var next = named
    let answer = change(&next)
    if next != named {
      named = next
    }
    return answer
  }
}
