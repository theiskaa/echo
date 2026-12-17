import EchoFront
import EchoLink
import EchoUI
import Foundation
import SwiftUI
import Testing

@testable import EchoApp

@MainActor
struct UpdatePresenterTests {
  private let release = UpdateRelease.fixture()

  @Test("Retry and Dismiss show only where they can work, and a failure shows its line whole")
  func failures() throws {
    for failure in [UpdateFailure.network, .inUse, .restore, .unfinished, .changed, .unstopped] {
      let card = try #require(UpdatePresenter.card(.failed(failure, release)))
      #expect((card.action != nil) == failure.canRetry)
      #expect((card.cancel != nil) == failure.canDismiss)
      #expect(card.lineLimit == nil)
    }
  }

  @Test("reopening can't be cancelled, and nothing shows while idle or checking quietly")
  func uncancellable() throws {
    let reopening = try #require(UpdatePresenter.card(.reopening))
    #expect(reopening.cancel == nil)
    #expect(UpdatePresenter.card(.idle) == nil)
    #expect(UpdatePresenter.card(.quietCheck) == nil)
  }

  @Test("a newer version that leaves Macs behind says which before Update, and one that doesn't only that it reopens")
  func warning() throws {
    let warned = try #require(UpdatePresenter.card(.available(release), warning: "Studio needs this update too."))
    #expect(warned.detail == UpdateWords.reopensAfter(warning: "Studio needs this update too."))
    #expect(warned.detail?.hasPrefix("Studio needs this update too.") == true)
    let plain = try #require(UpdatePresenter.card(.available(release)))
    #expect(plain.detail == UpdateWords.reopensAfter)
  }

  @Test("VoiceOver reads a newer version's warning with it, and only the version when there is none")
  func warningSaid() throws {
    let warned = try #require(UpdatePresenter.card(.available(release), warning: "Studio needs this update too."))
    let said = try #require(warned.announcement)
    #expect(said.hasPrefix(warned.line))
    #expect(said.contains("Studio needs this update too."))
    let plain = try #require(UpdatePresenter.card(.available(release)))
    #expect(plain.announcement == plain.line)
  }

  @Test("a staged update says what it waits for: a session to end, sharing to finish, the Mac left alone, or you back")
  func waits() throws {
    let words: [(UpdateWait, String)] = [
      (.sessions, UpdateWords.reopensWhenEnded),
      (.unused, UpdateWords.reopensWhenUnused),
      (.person, UpdateWords.reopensWhenBack),
      (.sharing, UpdateWords.reopensWhenDone),
    ]
    for (wait, detail) in words {
      let card = try #require(UpdatePresenter.card(.waiting(wait)))
      #expect(card.line == UpdateWords.ready)
      #expect(card.detail == detail)
    }
    #expect(Set(words.map(\.1)).count == words.count)
  }

  @Test(
    "however many Macs a warning names, and however long their names, its card fits the least window above a file's card",
    arguments: [
      (30, " Studio of the design team upstairs"),
      // With its number, each name is the most a Mac's own name may be: 255 bytes.
      (2, String(repeating: "W", count: 254)),
      (1, String(repeating: "W", count: 254)),
    ]
  )
  func warningFits(count: Int, name: String) throws {
    let paired = Array(1...count)
      .map { index in
        PairedMac(
          name: "\(index)\(name)",
          address: "studio-\(index).local",
          key: KeyHash(bytes: Data(repeating: UInt8(index), count: 32)),
          mayConnectHere: false
        )
      }
    let heard = Dictionary(uniqueKeysWithValues: paired.map { ($0.choiceID, 1) })
    let warning = UpdateWarning.line(wire: 3, paired: paired, looks: MacLooks(), heard: heard, current: 2)
    let state = try #require(UpdatePresenter.card(.available(release), warning: warning))
    let window = CGRect(origin: .zero, size: MainLayout.leastSize)
    let file = CGRect(x: window.maxX - CornerCardLayout.inset - 300, y: CornerCardLayout.inset, width: 300, height: 52)
    let room = CornerCardPlace.room(in: CornerCardPlace.area(in: window, above: file))
    let card = NSHostingController(rootView: CornerCard(state: state, primary: {}, cancel: {}))
    let asked = card.sizeThatFits(in: room)
    #expect(asked.height <= room.height)
  }
}
