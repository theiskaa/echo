import EchoModel
import Testing

@testable import EchoFront

struct KeyRowCatalogTests {
  @Test("every catalog key is kept by a name that reads back as the same key")
  func namesRoundTrip() {
    for key in KeyRowCatalog.groups.flatMap(\.keys) {
      let name = KeyRowCatalog.name(key)
      #expect(name != nil)
      #expect(name.flatMap(KeyRowCatalog.key(named:)) == key)
    }
  }

  @Test("a shortcut is kept by its id, and an empty id or an unknown name reads as nothing")
  func shortcutNames() {
    #expect(KeyRowCatalog.name(.shortcut("x1")) == "shortcut.x1")
    #expect(KeyRowCatalog.key(named: "shortcut.x1") == .shortcut("x1"))
    #expect(KeyRowCatalog.key(named: "shortcut.") == nil)
    #expect(KeyRowCatalog.key(named: "hyper") == nil)
  }

  @Test("no key stands in two groups")
  func groupsApart() {
    let keys = KeyRowCatalog.groups.flatMap(\.keys)
    #expect(Set(keys).count == keys.count)
  }

  @Test("the standard row places each key once, Actions alone on the left, and no key for the windows or for pointing")
  func standard() {
    let row = KeyRowCatalog.standard
    #expect(Set(row.placed).count == row.placed.count)
    #expect(row.left == [.palette])
    #expect(KeyRowCatalog.key(named: "pointing") == nil)
    #expect(row.placed.allSatisfy(KeyRowCatalog.isPlaceable))
    #expect(row.arrows)
    #expect(!row.placed.contains(.windows) && !row.placed.contains(.lastWindow))
  }

  @Test("the standard middle is esc and tab, the modifiers with ⌘ before ⇧, then Paste")
  func commandBeforeShift() {
    #expect(KeyRowCatalog.standard.middle == [.escape, .tab, .control, .option, .command, .shift, .paste])
  }

  @Test("More, the arrows and the keyboard's key can't be placed")
  func fixedKeys() {
    for key in [KeyRowKey.more, .arrows, .keyboard, .customize, .left] {
      #expect(!KeyRowCatalog.isPlaceable(key))
    }
    #expect(KeyRowCatalog.isPlaceable(.shortcut("a")))
  }
}
