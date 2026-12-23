import Testing

@testable import EchoModel

struct SidebarStateTests {
  // The sidebar beside the card, with this Mac's name and icon being changed on its row.
  private var editingThisMac: SidebarState {
    SidebarState(
      mode: .shown,
      overlay: false,
      topBand: 0,
      thisMac: ThisMacState(
        heading: "This Mac",
        name: "MacBook Pro",
        symbol: "laptopcomputer",
        line: "Shared",
        isSharing: true,
        shareLabel: "Share this Mac",
        person: nil,
        callouts: [],
        problemLine: nil
      ),
      macsHeading: "Your Macs",
      macs: [],
      nearbyHeading: "",
      nearby: [],
      selected: nil,
      isLooking: false,
      lookingTitle: "",
      pair: "",
      pairMac: "Pair",
      settings: "Settings",
      editor: MacEditorState(
        target: .thisMac,
        place: .onRow,
        name: "",
        placeholder: "MacBook Pro",
        nameLabel: "Name",
        note: "",
        icon: .laptop,
        choices: [],
        iconsLabel: "",
        reset: "",
        canReset: false,
        cancel: "Cancel",
        save: "Save"
      ),
      rename: "Rename",
      editLook: "Edit Name and Icon…",
      toggle: SidebarToggleState(show: "Show Sidebar", hide: "Hide Sidebar", keys: "⌃⌘S")
    )
  }

  @Test("the row chosen changes as another is chosen, not as its Mac answers at another address or is renamed")
  func chosenRow() {
    var state = editingThisMac
    state.macs = ["office", "studio"].map { name in
      PanelMac(
        id: name,
        name: name,
        detail: "",
        symbol: "",
        dot: nil,
        hint: nil,
        isDimmed: false,
        reach: .open,
        open: ""
      )
    }
    state.selected = .mac("office")
    let chosen = state.chosenRow
    #expect(chosen != nil)
    state.macs[0].id = "office.example.ts.net"
    state.macs[0].name = "Desk"
    state.selected = .mac("office.example.ts.net")
    #expect(state.chosenRow == chosen)
    state.selected = .mac("studio")
    #expect(state.chosenRow != chosen)
    state.selected = .add
    #expect(state.chosenRow == .add)
  }

  @Test("while the sidebar shows over the card, only that copy carries the editor, so it never opens twice")
  func editorOverTheCard() {
    var state = editingThisMac
    #expect(state.besideCard.editor != nil)
    state.overlay = true
    #expect(state.besideCard.editor == nil)
  }
}
