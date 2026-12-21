import Testing

@testable import EchoModel

struct SettingsContentNamesTests {
  // Sharing's page of a Mac named Workshop, shared, with both permissions.
  private let sharingPage = SharingPageState(
    name: "Workshop",
    symbol: "laptopcomputer",
    nameDetail: "Your other Macs see this name and icon.",
    edit: "Edit…",
    editor: nil,
    sharingTitle: "Sharing",
    share: SwitchRowState(title: "Share this Mac", detail: nil, isOn: true),
    shareProblem: nil,
    newMacs: NewMacsRowState(
      title: "New Macs can",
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

  // Macs' page: Office and Studio allowed, both with Sound, Studio with Unlock, Office opened from here, and Work
  // MacBook found.
  private let macsPage = MacsPageState(
    allowed: MacListState(
      title: "Allowed to open this Mac",
      macs: [
        RememberedMac(
          id: "allowed office",
          name: "Office",
          detail: "",
          symbol: "laptopcomputer",
          sound: RememberedMac.Switch(
            title: "Sound",
            shown: "Sound on",
            symbol: SettingsRowSymbols.sound,
            label: "Let Office hear this Mac",
            isOn: true,
            row: "Office"
          )
        ),
        RememberedMac(
          id: "allowed studio",
          name: "Studio",
          detail: "",
          symbol: "macstudio",
          sound: RememberedMac.Switch(
            title: "Sound",
            shown: "Sound off",
            symbol: SettingsRowSymbols.sound,
            label: "Let Studio hear this Mac",
            isOn: false,
            row: "studio"
          ),
          unlock: RememberedMac.Switch(
            title: "Unlock",
            shown: "Unlock off",
            symbol: SettingsRowSymbols.unlock,
            label: "Let Studio unlock this Mac",
            isOn: false,
            row: "studio"
          )
        ),
      ],
      empty: "",
      footnote: nil
    ),
    opened: MacListState(
      title: "Opened from this Mac",
      macs: [RememberedMac(id: "opened office", name: "Office", detail: "", symbol: "laptopcomputer")],
      empty: "",
      footnote: nil
    ),
    others: MacListState(
      title: "Other Macs",
      macs: [RememberedMac(id: "work", name: "Work MacBook", detail: "", symbol: "laptopcomputer")],
      empty: "",
      footnote: nil
    ),
    forget: "Forget"
  )

  @Test("Sharing's names are This Mac's, its rows' and its permissions', in the page's order")
  func sharing() {
    let names = SettingsContent.sharing(sharingPage).names
    #expect(
      names == [
        "Workshop", "Share this Mac", "New Macs can", "Open at login", "Permissions",
        "Screen & System Audio Recording", "Accessibility",
      ]
    )
  }

  @Test("Macs' names are each list's title followed by its Macs, then Sound and Unlock once each where a Mac has it")
  func macs() {
    let names = SettingsContent.macs(macsPage).names
    #expect(
      names == [
        "Allowed to open this Mac", "Office", "Studio", "Opened from this Mac", "Office", "Other Macs",
        "Work MacBook", "Sound", "Unlock",
      ]
    )
    var noMacs = macsPage
    noMacs.allowed.macs = []
    noMacs.opened.macs = []
    noMacs.others.macs = []
    let none = SettingsContent.macs(noMacs).names
    #expect(!none.contains("Sound"))
  }

  @Test("a row a page leaves out has no name to find")
  func leftOut() {
    let names = SettingsContent.about(AboutPageState(name: "Echo", version: "1", note: "", checksForUpdates: nil)).names
    #expect(names.isEmpty)
  }
}
