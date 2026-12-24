import Testing

@testable import EchoModel

struct SettingsContentNamesTests {
  // Sharing's page of a Mac named Workshop, shared, with both permissions.
  private let sharingPage = SharingPageState(
    name: "Workshop",
    symbol: "laptopcomputer",
    nameDetail: "Your other devices see this name and icon.",
    edit: "Edit…",
    editor: nil,
    sharingTitle: "Sharing",
    share: SwitchRowState(title: "Share this Mac", detail: nil, isOn: true),
    shareProblem: nil,
    newMacs: NewMacsRowState(
      title: "New devices can",
      detail: "",
      symbol: "checkmark.shield",
      watchAndControl: "Watch and control",
      onlyWatch: "Only watch",
      control: true
    ),
    openAtLogin: SwitchRowState(title: "Open at login", detail: nil, isOn: true),
    openAtLoginProblem: nil,
    permissionsTitle: "Permissions",
    permissions: [
      PermissionRowState(
        id: "screen",
        symbol: "",
        title: "Screen & System Audio Recording",
        detail: "",
        status: .on("On")
      ),
      PermissionRowState(id: "accessibility", symbol: "", title: "Accessibility", detail: "", status: .allow("Allow…")),
    ]
  )

  // Macs' page: Office with Sound, Studio with Sound and Unlock, and Attic with neither.
  private let macsPage = MacsPageState(
    macs: [
      card("Office", sound: soundSwitch),
      card("Studio", sound: soundSwitch, unlock: unlockSwitch),
      card("Attic"),
    ],
    empty: "",
    footnote: nil
  )

  private static let soundSwitch = MacCardState.Switch(
    title: "Sound",
    shown: "Sound on",
    symbol: "",
    label: "",
    isOn: true
  )

  private static let unlockSwitch = MacCardState.Switch(
    title: "Unlock",
    shown: "Unlock off",
    symbol: "",
    label: "",
    isOn: false
  )

  private static func card(
    _ name: String,
    sound: MacCardState.Switch? = nil,
    unlock: MacCardState.Switch? = nil
  ) -> MacCardState {
    MacCardState(id: name, name: name, symbol: "", detail: "", menuLabel: "", forgets: [], sound: sound, unlock: unlock)
  }

  @Test("Sharing's names are This Mac's, its rows' and its permissions', in the page's order")
  func sharing() {
    let names = SettingsContent.sharing(sharingPage).names
    #expect(
      names == [
        "Workshop", "Share this Mac", "New devices can", "Open at login", "Permissions",
        "Screen & System Audio Recording", "Accessibility",
      ]
    )
  }

  @Test("Macs' names are its Macs', then Sound and Unlock once each where a card has it")
  func macs() {
    #expect(SettingsContent.macs(macsPage).names == ["Office", "Studio", "Attic", "Sound", "Unlock"])
    var opened = macsPage
    opened.macs = [Self.card("Attic")]
    #expect(SettingsContent.macs(opened).names == ["Attic"])
  }

  @Test("a row a page leaves out has no name to find")
  func leftOut() {
    let names = SettingsContent.about(AboutPageState(name: "Echo", version: "1", note: "", checksForUpdates: nil)).names
    #expect(names.isEmpty)
  }
}
