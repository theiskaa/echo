import EchoModel
import Testing

struct PanelSelectionTests {
  private func mac(_ id: String, _ reach: PanelMac.Reach) -> PanelMac {
    PanelMac(id: id, name: id, detail: "", symbol: "", dot: nil, hint: nil, isDimmed: false, reach: reach, open: "")
  }

  // The panel's last rows, with the row that pairs an iPhone or iPad where `pairs` says so.
  private func menu(pairs: Bool = false) -> [PanelMenuEntry] {
    let pair = PanelMenuEntry(row: .pairCode, title: "Pair", event: .pairCode)
    return [PanelMenuEntry(row: .openEcho, title: "Open", event: .openEcho)] + (pairs ? [pair] : []) + [
      PanelMenuEntry(row: .settings, title: "Settings", keys: "⌘,", shortcut: ",", event: .settings),
      PanelMenuEntry(row: .checkUpdates, title: "Check", event: .checkUpdates),
      PanelMenuEntry(row: .quit, title: "Quit", keys: "⌘Q", shortcut: "q", event: .quit),
    ]
  }

  @Test("the keyboard lands on Macs that can be opened, then the menu commands, one at a time, wrapping round")
  func rows() {
    let macs = [mac("a", .open), mac("b", .closed), mac("c", .opening), mac("d", .open)]
    let rows = PanelSelection.rows(macs, menu: menu())
    #expect(rows == [.mac("a"), .mac("d"), .openEcho, .settings, .checkUpdates, .quit])
    #expect(PanelSelection.next(after: nil, step: 1, in: rows) == .mac("a"))
    #expect(PanelSelection.next(after: .mac("d"), step: 1, in: rows) == .openEcho)
    #expect(PanelSelection.next(after: .quit, step: 1, in: rows) == .mac("a"))
    #expect(PanelSelection.next(after: nil, step: -1, in: rows) == .quit)
    #expect(PanelSelection.next(after: nil, step: 1, in: []) == nil)
  }

  @Test("a Mac lit stays lit as it answers at another address, and Return opens it there")
  func anotherAddress() {
    var studio = mac("studio.local", .open)
    let lit = PanelSelection.rows([studio], menu: [])
    studio.id = "studio.example.ts.net"
    #expect(PanelSelection.rows([studio], menu: []) == lit)
    #expect(PanelSelection.event(for: lit.first, in: [studio], menu: []) == .open(id: "studio.example.ts.net"))
  }

  @Test("the row that pairs an iPhone or iPad is landed on above Settings, only where it shows, and Return opens it")
  func pairs() {
    let rows = PanelSelection.rows([mac("a", .open)], menu: menu(pairs: true))
    #expect(rows == [.mac("a"), .openEcho, .pairCode, .settings, .checkUpdates, .quit])
    #expect(PanelSelection.next(after: .openEcho, step: 1, in: rows) == .pairCode)
    #expect(PanelSelection.event(for: .pairCode, in: [], menu: menu(pairs: true)) == .pairCode)
    #expect(PanelSelection.event(for: .pairCode, in: [], menu: menu()) == nil)
  }

  @Test(
    "Return opens the lit Mac, Echo, Settings or Quit; a Mac named like a menu item is still a Mac; one closed does not"
  )
  func returnKey() {
    let macs = [mac("quit", .open), mac("b", .closed)]
    #expect(PanelSelection.event(for: .mac("quit"), in: macs, menu: menu()) == .open(id: "quit"))
    #expect(PanelSelection.event(for: .openEcho, in: macs, menu: menu()) == .openEcho)
    #expect(PanelSelection.event(for: .quit, in: macs, menu: menu()) == .quit)
    #expect(PanelSelection.event(for: .checkUpdates, in: macs, menu: menu()) == .checkUpdates)
    #expect(PanelSelection.event(for: .settings, in: macs, menu: menu()) == .settings)
    #expect(PanelSelection.event(for: .mac("b"), in: macs, menu: menu()) == nil)
    #expect(PanelSelection.event(for: .mac("gone"), in: macs, menu: menu()) == nil)
    #expect(PanelSelection.event(for: nil, in: macs, menu: menu()) == nil)
  }
}
