import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

struct KeyRowChoiceTests {
  private func data(_ object: [String: Any]) throws -> Data {
    try JSONSerialization.data(withJSONObject: object)
  }

  @Test("nothing kept, or a value that doesn't read, is the standard row with no shortcut")
  func nothingKept() {
    #expect(KeyRowChoice(data: nil).row == KeyRowCatalog.standard)
    #expect(KeyRowChoice(data: Data("not json".utf8)) == KeyRowChoice())
  }

  @Test("a row and shortcuts kept read back as they were")
  func roundTrip() {
    let shortcut = RowShortcut(id: "a", name: "Trash", modifiers: [.option, .shift, .command], key: .delete)
    let row = KeyRowArrangement(left: [.tab], middle: [.shortcut("a"), .mode, .function(15)], more: [], arrows: false)
    let choice = KeyRowChoice(arrangement: row, shortcuts: [shortcut])
    #expect(KeyRowChoice(data: choice.data) == choice)
  }

  @Test("a row never changed keeps only its version, so a later standard row reaches it")
  func standardNotKept() throws {
    let kept = try #require(KeyRowChoice().data)
    let object = try #require(try JSONSerialization.jsonObject(with: kept) as? [String: Any])
    #expect(Set(object.keys) == ["version"])
  }

  @Test("a field that doesn't read costs only that field")
  func fieldsReadAlone() throws {
    let kept = try data(["version": 1, "left": ["tab"], "middle": 7, "more": ["f1"], "arrows": false])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.tab])
    #expect(row.middle == KeyRowCatalog.standard.middle.filter { $0 != .tab })
    #expect(row.more == [.function(1)])
    #expect(!row.arrows)
  }

  @Test("a list holding no names reads as no list, so the field is the standard one")
  func otherShape() throws {
    let kept = try data(["middle": [["name": "tab"]], "more": ["f1"]])
    #expect(KeyRowChoice(data: kept).row.middle == KeyRowCatalog.standard.middle)
  }

  @Test("a shortcut kept twice under one id is read once, the first")
  func duplicateShortcut() throws {
    let kept = try data([
      "shortcuts": ["One", "Two"].map { ["id": "a", "name": $0, "modifiers": ["command"], "key": ["named": "left"]] }
    ])
    let shortcuts = KeyRowChoice(data: kept).shortcuts
    #expect(shortcuts.map(\.name) == ["One"])
  }

  @Test("an unknown name is dropped, a key kept twice stays where it first stands, and Pointing comes back")
  func mended() throws {
    let kept = try data(["left": ["tab", "hyper"], "middle": ["tab", "shift"], "more": ["more", "f2"]])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.tab])
    #expect(row.middle == [.shift, .mode])
    #expect(row.more == [.function(2)])
  }

  @Test("a third key on the left leads the middle")
  func thirdLeft() throws {
    let kept = try data(["left": ["escape", "command", "tab"], "middle": ["pointing"]])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.escape, .command])
    #expect(row.middle == [.tab, .mode])
  }

  @Test("a shortcut's key whose shortcut is gone leaves the row")
  func goneShortcut() throws {
    let kept = try data(["middle": ["shortcut.gone", "pointing"]])
    #expect(KeyRowChoice(data: kept).row.middle == [.mode])
  }

  @Test("a shortcut whose key a shortcut can't hold doesn't read")
  func badShortcut() throws {
    let kept = try data(["shortcuts": [["id": "a", "name": "", "modifiers": ["command"], "key": ["named": "paste"]]]])
    #expect(KeyRowChoice(data: kept).shortcuts.isEmpty)
  }

  @Test("a row kept by an older version gains the keys a later one added, at More's end")
  func addedKeys() throws {
    let kept = try data(["version": 1, "middle": ["pointing"], "more": ["f1"]])
    let choice = KeyRowChoice(data: kept, added: [(version: 2, keys: [.lookUp])])
    #expect(choice.row.more == [.function(1), .lookUp])
    let newer = try data(["version": 2, "middle": ["pointing"], "more": ["f1"]])
    #expect(KeyRowChoice(data: newer, added: [(version: 2, keys: [.lookUp])]).row.more == [.function(1)])
  }
}
