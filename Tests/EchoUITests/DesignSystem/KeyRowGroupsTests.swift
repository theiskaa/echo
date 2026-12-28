import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowGroupsTests {
  private let page: [KeyRowKey] = [.escape, .tab, .control, .option, .command, .shift, .paste]

  @Test("the modifiers stand a gap off the keys before them and most of one off a lone key after them")
  func parted() {
    let groups = KeyRowGroups(page, key: KeyRowLayout.key, cell: KeyRowLayout.cell)
    #expect(groups.shift(.control) - groups.shift(.tab) == KeyRowLayout.groupGap)
    #expect(groups.shift(.paste) - groups.shift(.shift) > KeyRowLayout.groupGap / 2)
    #expect(groups.shift(.escape) == 0)
  }

  @Test("the circles of two keys of a group never meet, at the narrowest cells and with two modifiers between gaps")
  func circlesClear() {
    let pair: [KeyRowKey] = [.escape, .tab, .command, .shift, .paste]
    let circle = KeyRowFit.highlight(key: KeyRowLayout.key)
    for keys in [page, pair] {
      for cell in [KeyRowLayout.cellLeast, KeyRowLayout.cell] {
        let groups = KeyRowGroups(keys, key: KeyRowLayout.key, cell: cell)
        for (left, right) in zip(keys, keys.dropFirst()) where left.isModifier == right.isModifier {
          #expect(cell + groups.shift(right) - groups.shift(left) >= circle + KeyRowLayout.groupClear)
        }
        #expect(groups.shift(.shift) < groups.shift(.paste))
      }
    }
  }

  @Test("modifiers standing among other keys are not parted")
  func scattered() {
    let mixed: [KeyRowKey] = [.control, .escape, .option, .tab, .command]
    let groups = KeyRowGroups(mixed, key: KeyRowLayout.key, cell: KeyRowLayout.cell)
    #expect(mixed.allSatisfy { groups.shift($0) == 0 })
  }
}
