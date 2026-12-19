import EchoFront
import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

/// The Mac at the far end of a visit as it pastes: what is on its clipboard, set by text the viewer sends ahead of a ⌘V
/// and by each paste it lands there, and what was on it as each ⌘V it read, or each paste it landed, pasted. It reads
/// the viewer's input as it comes, as a Mac posts it; the test lands or fails each transfer it took when it chooses, so
/// a transfer's end and the input around it can come in any order, or has it land each at once from some point. A
/// paste lands, on the clipboard and pasted, only while no let go came since its offer, as a Mac's does. A drop it held
/// as the link went, which the viewer takes up again, it no longer holds: one it read whole, which may have landed,
/// never goes again.
final class PastingMac: Sendable {
  /// A transfer the Mac took, every piece read, which waits for the test to land or fail it.
  struct Taken: Sendable {
    let stream: SideStream<FileMessage>
    let offer: FileOffer
    /// How many let goes the Mac had read as the offer came.
    let since: Int
  }

  /// What the Mac's clipboard held as it read each ⌘V, or what each paste it landed pasted, in order.
  let pasted = Told<String>()
  /// Each key going down that is no ⌘V, as the Mac read it.
  let typed = Told<UInt16>()
  /// Each ⌘V's V going down, true, and each V coming up, false, in the order the Mac read them.
  let vs = Told<Bool>()
  private let letGoes = Told<Void>()
  private let link: Link
  private let clipboard = Told<String>()
  private let offered = Told<Taken>()
  private let atOnce = Told<Bool>()

  /// The Mac's side of `link`, holding `copied` on its clipboard: it reads the viewer's input and takes its transfers
  /// from now on.
  ///
  /// - Parameters:
  ///   - link: The Mac's end of the link.
  ///   - copied: What its clipboard holds at first.
  init(_ link: Link, holding copied: String) {
    self.link = link
    clipboard.record(copied)
    // Unstructured: reads the viewer's input in order until the link closes, as the test ends.
    Task { [link, clipboard, pasted, typed, vs, letGoes] in
      while let message = try? await link.input.receive() {
        switch message {
        case .letGo:
          letGoes.record(())
        case .clipboard(let text):
          clipboard.record(text.text)
        case .paste(let paste):
          clipboard.record(paste.text.text)
          pasted.record(paste.text.text)
          vs.record(true)
        case .key(let key) where key.down && key.code == KeyCode.v && key.modifiers.contains(.command):
          pasted.record(clipboard.last ?? "")
          vs.record(true)
        case .key(let key) where !key.down && key.code == KeyCode.v:
          vs.record(false)
        case .key(let key) where key.down:
          typed.record(key.code)
        default:
          break
        }
      }
    }
    // Unstructured: takes each transfer the viewer opens until the link closes: its offer, then every piece.
    Task { [self, link, offered, atOnce, letGoes] in
      for await stream in link.fileStreams() {
        let opening = try? await stream.next()
        let since = letGoes.all.count
        if case .resume = opening {
          try? await stream.send(.refuse(.gone))
          try? await stream.finish()
          await stream.end()
          continue
        }
        guard case .offer(let offer) = opening else {
          await stream.end()
          continue
        }
        guard (try? await stream.send(.accept)) != nil else {
          continue
        }
        var ledger = SideCredit()
        while let message = try? await stream.next() {
          if case .done = message {
            break
          }
          _ = ledger.add(SideCredit.cost(of: message))
          if let more = ledger.wrote(SideCredit.cost(of: message)) {
            try? await stream.send(.credit(more))
          }
        }
        let taken = Taken(stream: stream, offer: offer, since: since)
        offered.record(taken)
        if atOnce.last == true {
          try? await self.land(taken)
        }
      }
    }
  }

  /// Every transfer taken from now on lands at once.
  func landsAtOnce() {
    atOnce.record(true)
  }

  /// How many let goes the Mac read.
  var letGone: Int {
    letGoes.all.count
  }

  /// The transfers taken so far, in order.
  var taken: [Taken] {
    offered.all
  }

  /// The transfer taken at `index`, counting from 0; one not taken fails the test where it was asked for.
  ///
  /// - Parameters:
  ///   - index: Its place in the order taken.
  ///   - sourceLocation: Where the test asked.
  /// - Returns: The transfer.
  /// - Throws: The issue of a transfer not taken.
  func taken(at index: Int, sourceLocation: SourceLocation = #_sourceLocation) throws -> Taken {
    try offered.told(index, sourceLocation: sourceLocation)
  }

  /// Waits until `count` transfers were taken.
  func took(_ count: Int) async {
    await offered.until { [offered] in offered.all.count >= count }
  }

  /// Lands a transfer: a drop is saved; a paste goes on the clipboard and is pasted, by the name it was offered under,
  /// unless a let go came since its offer, which drops it.
  func land(_ taken: Taken) async throws {
    let landing: FileMessage
    if taken.offer.purpose == .dropped {
      landing = .landed(FileLanding(outcome: .saved, name: taken.offer.name))
    } else if letGoes.all.count == taken.since {
      clipboard.record(taken.offer.name)
      pasted.record(taken.offer.name)
      landing = .landed(FileLanding(outcome: .onClipboard, name: taken.offer.name))
    } else {
      landing = .failed(.cancelled)
    }
    try await taken.stream.send(landing)
    try await taken.stream.finish()
    await taken.stream.end()
  }

  /// Fails a transfer, as one the Mac couldn't write: its clipboard keeps what it held.
  func fail(_ taken: Taken) async throws {
    try await taken.stream.send(.failed(.couldntWrite))
    try await taken.stream.finish()
    await taken.stream.end()
  }

  /// Waits until the Mac read a let go after `taken`'s offer came, and everything the viewer sent before it.
  func readLetGo(after taken: Taken) async {
    await letGoes.until { [letGoes] in letGoes.all.count > taken.since }
  }

  /// Whether every V that went down came up before the next went down, and the last came up.
  var vsComeUp: Bool {
    let vs = vs.all
    let pairs = zip(vs, vs.dropFirst())
    return vs.last != true && pairs.allSatisfy { !($0 && $1) }
  }

  /// Waits until the viewer's key `code` went down, after everything sent before it.
  func read(upTo code: UInt16) async {
    await typed.until { [typed] in typed.all.contains(code) }
  }
}
