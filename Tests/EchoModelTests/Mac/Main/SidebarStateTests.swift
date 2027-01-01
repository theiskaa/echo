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
      macsHeading: "Your Devices",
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
        title: "",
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
    state.macs = ["office", "studio"].map(Self.mac)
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

  @Test("the person chose another row where both were listed, not where a look lost the Mac chosen or found it again")
  func choseAnother() {
    var den = editingThisMac
    den.macs = [Self.mac("office")]
    den.nearby = [Self.mac("den")]
    den.selected = .mac("den")
    var pair = den
    pair.selected = .add
    // Its page lists those nearby in the sidebar's place.
    pair.nearby = []
    #expect(pair.choseAnother(since: den) && den.choseAnother(since: pair))
    #expect(!den.choseAnother(since: den))
    var lost = den
    lost.nearby = [Self.mac("den.local")]
    lost.selected = .mac("office")
    #expect(!lost.choseAnother(since: den) && !den.choseAnother(since: lost))
    // The card may stay that Mac's though its row is gone, as over how a visit there ended.
    var gone = lost
    gone.selected = .mac("den")
    pair.nearby = lost.nearby
    #expect(gone.chosenRow == nil && pair.choseAnother(since: gone))
    #expect(!gone.choseAnother(since: den) && !den.choseAnother(since: gone))
  }

  @Test("while the sidebar shows over the card, only that copy carries the editor, so it never opens twice")
  func editorOverTheCard() {
    var state = editingThisMac
    #expect(state.besideCard.editor != nil)
    state.overlay = true
    #expect(state.besideCard.editor == nil)
  }

  // A Mac's row, at the address it is named by.
  private static func mac(_ name: String) -> PanelMac {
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
}
