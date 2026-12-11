import EchoWire
import Testing

@testable import EchoMobile

struct FieldKeyboardTests {
  private func focus(_ field: Focus.Field, turn: UInt8) -> Focus {
    Focus(window: nil, caret: nil, field: field, turn: turn)
  }

  // A keyboard rule that has heard where things stand: `field`, on turn 0.
  private func standing(_ field: Focus.Field) -> FieldKeyboard {
    var rule = FieldKeyboard()
    _ = rule.heard(focus(field, turn: 0), at: .zero)
    return rule
  }

  @Test("the first focus heard only says where things stand, even in a field")
  func firstFocus() {
    var rule = FieldKeyboard()
    let wait = rule.heard(focus(.text, turn: 5), at: .zero)
    let change = rule.due(at: .seconds(1), up: false, busy: false)
    #expect(wait == nil)
    #expect(change == nil)
  }

  @Test("a new turn into a field brings the keyboard once it settles, and a newer turn before then decides instead")
  func show() {
    var rule = standing(.notText)
    let wait = rule.heard(focus(.secret, turn: 1), at: .zero)
    let early = rule.due(at: .milliseconds(100), up: false, busy: false)
    let settled = rule.due(at: FieldKeyboard.showAfter, up: false, busy: false)
    _ = rule.heard(focus(.text, turn: 2), at: .zero)
    _ = rule.heard(focus(.unknown, turn: 3), at: .milliseconds(100))
    let replaced = rule.due(at: .seconds(1), up: false, busy: false)
    #expect(wait == FieldKeyboard.showAfter)
    #expect(early == nil)
    #expect(settled == .show)
    #expect(replaced == nil)
  }

  @Test("the same turn again, as the caret moves, changes nothing")
  func sameTurn() {
    var rule = standing(.notText)
    let wait = rule.heard(focus(.text, turn: 0), at: .zero)
    #expect(wait == nil)
  }

  @Test("leaving a field for what takes no typing takes the keyboard away once it settles, unless text waits")
  func hide() {
    var rule = standing(.text)
    let wait = rule.heard(focus(.notText, turn: 1), at: .zero)
    let busy = rule.due(at: FieldKeyboard.hideAfter, up: true, busy: true)
    _ = rule.heard(focus(.text, turn: 2), at: .zero)
    _ = rule.heard(focus(.notText, turn: 3), at: .zero)
    let settled = rule.due(at: FieldKeyboard.hideAfter, up: true, busy: false)
    #expect(wait == FieldKeyboard.hideAfter)
    #expect(busy == nil)
    #expect(settled == .hide)
  }

  @Test("passing through what takes no typing between two fields keeps the keyboard")
  func passing() {
    var rule = standing(.text)
    _ = rule.heard(focus(.notText, turn: 1), at: .zero)
    _ = rule.heard(focus(.text, turn: 2), at: .milliseconds(50))
    let change = rule.due(at: .seconds(1), up: true, busy: false)
    #expect(change == .show)
  }

  @Test("a keyboard the person brought where nothing takes typing stays as focus moves between such places")
  func personsKeyboard() {
    var rule = standing(.notText)
    rule.personChose()
    let wait = rule.heard(focus(.notText, turn: 1), at: .zero)
    #expect(wait == nil)
  }

  @Test("a keyboard the person hid before it came stays hidden until the turn changes")
  func personsHide() {
    var rule = standing(.notText)
    _ = rule.heard(focus(.text, turn: 1), at: .zero)
    rule.personChose()
    let held = rule.due(at: .seconds(1), up: false, busy: false)
    _ = rule.heard(focus(.text, turn: 2), at: .seconds(1))
    let next = rule.due(at: .seconds(2), up: false, busy: false)
    #expect(held == nil)
    #expect(next == .show)
  }

  @Test("a hardware keyboard takes away only a keyboard focus brought")
  func hardwareKeyboard() {
    var rule = standing(.notText)
    _ = rule.heard(focus(.text, turn: 1), at: .zero)
    _ = rule.due(at: .seconds(1), up: false, busy: false)
    let brought = rule.hardwareKeyboardAttached()
    _ = rule.heard(focus(.text, turn: 2), at: .seconds(1))
    _ = rule.due(at: .seconds(2), up: false, busy: false)
    rule.personChose()
    let persons = rule.hardwareKeyboardAttached()
    #expect(brought)
    #expect(!persons)
  }

  @Test("starting over makes the next focus only say where things stand")
  func startOver() {
    var rule = standing(.notText)
    rule.startOver()
    let wait = rule.heard(focus(.text, turn: 1), at: .zero)
    #expect(wait == nil)
  }
}
