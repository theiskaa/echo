import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct MobileSettingsSessionTests {
  private let studio = MacEdit(.other(id: "studio"), place: .onPage, own: "Studio", look: MacLook())
  private let desk = MacEdit(.other(id: "desk"), place: .onRow, own: "Desk", look: MacLook())

  @Test("a shortcut's form opens over Customize Keys, and going back from it lets its draft go")
  func shortcutForm() {
    var session = MobileSettingsSession()
    _ = session.open()
    session.openShortcut(ShortcutDraft(new: "a"))
    #expect(session.path == [.section(.keyboard), .customizeKeys, .shortcut])
    #expect(session.shortcut?.id == "a")
    session.show([.section(.keyboard), .customizeKeys])
    #expect(session.shortcut == nil)
    session.openShortcut(ShortcutDraft(new: "b"))
    session.closeShortcut()
    #expect(session.path == MobileSettingsSession.customizeKeys)
    #expect(session.shortcut == nil)
  }

  @Test("Settings opens on its first page, also after pages were open when it closed")
  func opensOnFirstPage() {
    var session = MobileSettingsSession()
    _ = session.open()
    #expect(session.isOpen)
    #expect(session.path.isEmpty)
    session.show([.section(.macs), .mac("studio")])
    _ = session.close()
    #expect(!session.isOpen)
    _ = session.open()
    #expect(session.path.isEmpty)
  }

  @Test("the control shortcut's page is where a shortcut is recorded only while it is the page in front")
  func controlShortcutInFront() {
    var session = MobileSettingsSession()
    _ = session.open()
    #expect(!session.showsControlShortcut)
    session.show([.section(.keyboard), .controlShortcut])
    #expect(session.showsControlShortcut)
    session.show([.section(.keyboard)])
    #expect(!session.showsControlShortcut)
  }

  @Test("opening Settings gives back the name being changed from a Mac's row or page, to keep as it shows")
  func openingKeepsDraft() {
    var session = MobileSettingsSession()
    _ = session.edit(desk)
    _ = session.answer(.name("Garage"))
    let kept = session.open()
    #expect(kept?.look == MacLook(name: "Garage"))
    #expect(session.editing == nil)
    #expect(session.isOpen)
  }

  @Test("closing Settings gives back the name being changed, to keep as it shows")
  func closingKeepsDraft() {
    var session = MobileSettingsSession()
    _ = session.open()
    _ = session.edit(studio)
    _ = session.answer(.name("Garage"))
    let kept = session.close()
    #expect(kept?.look == MacLook(name: "Garage"))
    #expect(session.editing == nil)
  }

  @Test("starting a second change gives back the first, to keep")
  func secondEditKeepsFirst() {
    var session = MobileSettingsSession()
    _ = session.edit(studio)
    _ = session.answer(.icon(.iMac))
    let kept = session.edit(desk)
    #expect(kept?.mac == .other(id: "studio"))
    #expect(kept?.look == MacLook(icon: .iMac))
    #expect(session.editing == desk)
  }

  @Test("Save gives the draft back and ends it, and Cancel ends it with nothing to keep")
  func saveAndCancel() {
    var session = MobileSettingsSession()
    _ = session.edit(studio)
    _ = session.answer(.name("Garage"))
    #expect(session.answer(.cancel) == nil)
    #expect(session.editing == nil)
    _ = session.edit(studio)
    #expect(session.answer(.save)?.mac == .other(id: "studio"))
    #expect(session.editing == nil)
  }

  @Test("a Mac's page goes as Forget is asked for it, and the pages under it stay")
  func forgettingLeavesItsPage() {
    var session = MobileSettingsSession()
    _ = session.open()
    session.show([.section(.macs), .mac("studio")])
    session.forgetting("studio")
    #expect(session.path == [.section(.macs)])
  }

  @Test("a failed Forget shows why until Settings closes or a Forget goes through")
  func failureShows() {
    var session = MobileSettingsSession()
    _ = session.open()
    session.show([.section(.macs)])
    session.couldNotForget("The Macs couldn't be saved.")
    #expect(session.forgetFailed == "The Macs couldn't be saved.")
    #expect(session.path == [.section(.macs)])
    session.forgot("desk")
    #expect(session.forgetFailed == nil)
    session.couldNotForget("The Macs couldn't be saved.")
    _ = session.close()
    #expect(session.forgetFailed == nil)
  }

  @Test("a Forget that fails while Settings is closed opens it on Macs, where it says why")
  func failureOpensMacs() {
    var session = MobileSettingsSession()
    session.couldNotForget("The Macs couldn't be saved.")
    #expect(session.isOpen)
    #expect(session.path == [.section(.macs)])
    #expect(session.forgetFailed == "The Macs couldn't be saved.")
  }

  @Test("a Mac forgotten takes the change to its name with it, and leaves another Mac's")
  func forgottenDropsItsDraft() {
    var session = MobileSettingsSession()
    _ = session.edit(studio)
    session.forgot("desk")
    #expect(session.editing == studio)
    session.forgot("studio")
    #expect(session.editing == nil)
  }
}
