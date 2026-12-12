import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// Everything held on the Mac comes up by one path as what held it stops being followed here.
@MainActor
struct StageInputReleaseTests {
  /// What stops the stage following the keys.
  enum Loss: CaseIterable {
    case windowResignedKey
    case keyboardWent
    case keyboardPutAway
    case sceneDisconnected
  }

  @Test("each loss ends a held Delete at once, with its one up", arguments: Loss.allCases)
  func deleteEnds(_ loss: Loss) throws {
    let (input, sent) = StageInput.controlling()
    input.typeDelete()
    lose(input, loss)
    #expect(try sent.all == [.key(KeyCode.delete, true), .key(KeyCode.delete, false)])
  }

  @Test(
    "each loss lets the row's keys and latches up, so the person starts again from nothing",
    arguments: Loss.allCases
  )
  func rowLetGo(_ loss: Loss) throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.option)
    input.row(.press(.escape), at: .seconds(1))
    lose(input, loss)
    let ups = sent.all.compactMap { message -> UInt16? in
      guard case .key(let key) = message, !key.down else {
        return nil
      }
      return key.code
    }
    #expect(ups == [KeyCode.escape, KeyCode.leftOption])
    #expect(input.row.latches[.option] == .off)
    input.row(.lift(.escape), at: .seconds(2))
    #expect(sent.all.count == 4)
  }

  private func lose(_ input: StageInput, _ loss: Loss) {
    switch loss {
    case .windowResignedKey: input.windowResignedKey()
    case .keyboardWent: input.keyboardWent()
    case .keyboardPutAway:
      input.typing = true
      input.typing = false
    case .sceneDisconnected: input.sceneDisconnected()
    }
  }
}
