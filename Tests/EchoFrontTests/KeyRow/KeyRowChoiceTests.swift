import EchoModel
import EchoWire
import Foundation
import Testing

@testable import EchoFront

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
    let row = KeyRowArrangement(left: [.tab], middle: [.shortcut("a"), .function(15)], more: [], arrows: false)
    var choice = KeyRowChoice(arrangement: row, shortcuts: [shortcut])
    #expect(KeyRowChoice(data: choice.data) == choice)
    choice = KeyRowEditing.apply(.move(.function(15), to: .left, before: nil), to: choice, at: .sides)
    #expect(choice.sides != nil && KeyRowChoice(data: choice.data) == choice)
  }

  @Test("a shortcut of a character is kept by it and reads back; one that would lock the Mac is dropped")
  func characterKept() throws {
    let slash = RowShortcut(id: "a", name: "", modifiers: .command, key: .character("/"))
    let choice = KeyRowChoice(shortcuts: [slash])
    #expect(KeyRowChoice(data: choice.data) == choice)
    #expect(KeyRowCatalog.name(.character("/")) == "character./")
    let lock = ["id": "b", "modifiers": ["control", "command"], "key": ["named": "character.q"]] as [String: Any]
    #expect(KeyRowChoice(data: try data(["shortcuts": [lock]])).shortcuts.isEmpty)
  }

  @Test("a favorite that is one of the Mac's commands is kept by its name and reads back, an unknown one dropped")
  func commandKept() throws {
    let row = KeyRowArrangement(left: [], middle: [.tab], more: [.macCommand(.redo), .spotlight], arrows: true)
    let choice = KeyRowChoice(arrangement: row)
    #expect(KeyRowChoice(data: choice.data) == choice)
    #expect(KeyRowCatalog.name(.macCommand(.redo)) == "command.redo")
    let kept = try data(["more": ["command.undo", "command.lockScreen", "home"]])
    #expect(KeyRowChoice(data: kept).row.more == [.macCommand(.undo), .home])
  }

  @Test("a row kept with the Pointing key reads back without it, the rest as it was")
  func pointingDropped() throws {
    let kept = try data(["left": ["tab"], "middle": ["pointing", "shift", "f15"], "more": ["home", "pointing"]])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.palette, .tab])
    #expect(row.middle == [.shift, .function(15)])
    #expect(row.more == [.home])
  }

  @Test("a row never changed keeps only its version, so a later standard row reaches it")
  func standardNotKept() throws {
    let kept = try #require(KeyRowChoice().data)
    let object = try #require(try JSONSerialization.jsonObject(with: kept) as? [String: Any])
    #expect(Set(object.keys) == ["version"])
  }

  @Test("a row the person arranged before the standard row changed is kept as they left it, Actions first on the left")
  func savedRowKept() throws {
    let kept = try data([
      "version": 1, "left": ["escape", "command"], "middle": ["shift", "option", "control", "tab", "paste"],
      "more": ["f1"], "arrows": true,
    ])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.palette, .escape, .command])
    #expect(row.middle == [.shift, .option, .control, .tab, .paste])
    #expect(row != KeyRowCatalog.standard)
  }

  @Test("a field that doesn't read costs only that field")
  func fieldsReadAlone() throws {
    let kept = try data(["version": 1, "left": ["tab"], "middle": 7, "more": ["f1"], "arrows": false])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.palette, .tab])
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

  @Test("an unknown name is dropped, and a key kept twice stays where it first stands")
  func mended() throws {
    let kept = try data(["left": ["tab", "hyper"], "middle": ["tab", "shift"], "more": ["more", "f2"]])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.palette, .tab])
    #expect(row.middle == [.shift])
    #expect(row.more == [.function(2)])
  }

  @Test("a third key on the left beside Actions leads the middle")
  func thirdLeft() throws {
    let kept = try data(["left": ["escape", "command", "tab", "palette"], "middle": ["shift"]])
    let row = KeyRowChoice(data: kept).row
    #expect(row.left == [.escape, .command, .palette])
    #expect(row.middle == [.tab, .shift])
  }

  @Test("Actions stays in the part it was placed in, and leads the left card where a row holds it nowhere")
  func actionsAlwaysThere() {
    let left = { (more: [KeyRowKey]) in
      KeyRowChoice(arrangement: KeyRowArrangement(left: [.escape], middle: [], more: more, arrows: true)).row.left
    }
    #expect(left([]) == [.palette, .escape])
    #expect(left([.palette]) == [.escape])
  }

  @Test("a shortcut's key whose shortcut is gone leaves the row")
  func goneShortcut() throws {
    let kept = try data(["middle": ["shortcut.gone", "tab"]])
    #expect(KeyRowChoice(data: kept).row.middle == [.tab])
  }

  @Test("a shortcut whose key a shortcut can't hold doesn't read")
  func badShortcut() throws {
    let kept = try data(["shortcuts": [["id": "a", "name": "", "modifiers": ["command"], "key": ["named": "paste"]]]])
    #expect(KeyRowChoice(data: kept).shortcuts.isEmpty)
  }

  @Test("the commands the person chose read back in the panel's order, unknown ones dropped")
  func commandsKept() throws {
    let chosen = KeyRowChoice(commands: [.undo, .quitApp])
    #expect(KeyRowChoice(data: chosen.data).panelCommands == [.undo, .quitApp])
    let kept = try data(["commands": ["quitApp", "teleport", "copy"]])
    #expect(KeyRowChoice(data: kept).panelCommands == [.copy, .quitApp])
    #expect(KeyRowChoice(data: kept).row == KeyRowCatalog.standard)
  }

  @Test("commands never chosen are the standard ones, Quit App left off")
  func commandsStandard() {
    #expect(KeyRowChoice().panelCommands == KeyRowCommands.standard)
    #expect(KeyRowChoice(data: KeyRowChoice().data).commands == nil)
  }

  @Test("a choice is kept as exactly this sorted value, and that value reads back as the same choice")
  func exactValue() throws {
    let trash = RowShortcut(id: "a", name: "Trash", modifiers: [.command, .option, .shift], key: .delete)
    let slash = RowShortcut(id: "b", name: "", modifiers: .control, key: .character("/"))
    let row = KeyRowArrangement(
      left: [.palette, .tab],
      middle: [.shortcut("a"), .function(15), .macCommand(.undo)],
      more: [.home, .shortcut("b")],
      arrows: false
    )
    let choice = KeyRowChoice(arrangement: row, shortcuts: [trash, slash], commands: [.undo, .quitApp])
    let kept =
      #"{"arrows":false,"commands":["undo","quitApp"],"left":["palette","tab"],"#
      + #""middle":["shortcut.a","f15","command.undo"],"more":["home","shortcut.b"],"#
      + #""shortcuts":[{"id":"a","key":{"named":"delete"},"modifiers":["option","shift","command"],"name":"Trash"},"#
      + #"{"id":"b","key":{"named":"character.\/"},"modifiers":["control"],"name":""}],"version":1}"#
    let data = try #require(choice.data)
    #expect(String(decoding: data, as: UTF8.self) == kept)
    #expect(KeyRowChoice(data: Data(kept.utf8)) == choice)
  }

  @Test("a row never changed is kept as its version alone, and commands turned all off as an empty list, not none")
  func absentAndEmpty() throws {
    let standard = try #require(KeyRowChoice().data)
    #expect(String(decoding: standard, as: UTF8.self) == #"{"version":1}"#)
    let none = try #require(KeyRowChoice(commands: []).data)
    #expect(String(decoding: none, as: UTF8.self) == #"{"commands":[],"version":1}"#)
    #expect(KeyRowChoice(data: none).commands == [])
    #expect(KeyRowChoice(data: none).panelCommands.isEmpty)
    #expect(KeyRowChoice(data: standard).commands == nil)
  }

  @Test("commands kept out of order or unknown read back in the panel's order, the unknown dropped")
  func commandsReadInOrder() {
    let kept = #"{"commands":["quitApp","launchRockets","undo",7],"version":1}"#
    #expect(KeyRowChoice(data: Data(kept.utf8)).commands == [.undo, .quitApp])
  }
}
