import AppKit
import Testing

@testable import EchoFront
@testable import EchoMac

@MainActor
struct DockMenuTests {
  private let controlling = ViewerMenuState(
    connected: true,
    canControl: true,
    controlling: true,
    showsStats: false,
    scale: .fit
  )

  @Test("while controlling the Dock menu gives control back, once, with no key")
  func givesBack() throws {
    var given = 0
    let menu = try #require(DockMenu.make(controlling) { given += 1 })
    let item = try #require(menu.items.first)
    #expect(menu.items.count == 1)
    #expect(item.title == MenuBarWords.giveBack)
    #expect(item.keyEquivalent.isEmpty)
    let target = try #require(item.target as? NSObject)
    target.perform(item.action, with: item)
    #expect(given == 1)
  }

  @Test("while watching or without a visit the Dock menu has nothing of Echo's")
  func nothingWhileWatching() {
    var watching = controlling
    watching.controlling = false
    #expect(DockMenu.make(watching) {} == nil)
    #expect(DockMenu.make(nil) {} == nil)
  }
}
