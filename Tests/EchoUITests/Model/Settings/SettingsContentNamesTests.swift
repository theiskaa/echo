import Testing

@testable import EchoUI

struct SettingsContentNamesTests {
  @Test("Sharing's names are This Mac's, its rows' and its permissions', in the page's order")
  func sharing() {
    let names = SettingsContent.sharing(PreviewStates.settingsSharing).names
    #expect(
      names == [
        "issBook", "Share this Mac", "New Macs can", "Open at login", "Permissions",
        "Screen & System Audio Recording", "Accessibility",
      ]
    )
  }

  @Test("Macs' names are each list's title followed by its Macs, then Sound once where a Mac has it")
  func macs() {
    let names = SettingsContent.macs(PreviewStates.settingsMacs).names
    #expect(
      names == [
        "Allowed to open this Mac", "isswork", "Studio", "Opened from this Mac", "isswork", "Other Macs",
        "Work MacBook", "Sound",
      ]
    )
    let none = SettingsContent.macs(PreviewStates.settingsNoMacs).names
    #expect(!none.contains("Sound"))
  }

  @Test("a row a page leaves out has no name to find")
  func leftOut() {
    let names = SettingsContent.about(AboutPageState(name: "Echo", version: "1", note: "", checksForUpdates: nil)).names
    #expect(names.isEmpty)
  }
}
