import SwiftUI

/// The page for adding a Mac on iOS: one column down the ground of a page of lists, everything from one leading edge.
/// Its title, large, then three groups. The Macs found, each on the tile the home draws a Mac on, with Pair, the page's
/// one blue button, a group for each place they were found that shows only with one; or, while there is none, that Echo
/// looks or found none, and what to do on the Mac. "Somewhere else": the field for a Mac's Tailscale name, with Pair at
/// its end once what is typed is a name or an address, and under it the row that opens the camera to scan a Mac's code,
/// or in its place why Echo can't use the camera, with Open Settings where the person can change that; under both, what
/// to type, once what is typed can't be a name or an address. "Before you pair": what Macs will see this device as,
/// until it first pairs, a row that opens Settings where its name is typed, and where to get Echo for the Mac, a row
/// that shares the link. Over them all, that Local Network is off for Echo, with Open Settings, when a look found it
/// so. The page is iOS's own because pairing starts on it: the Mac's empty page only says what to do, and the Macs it
/// finds are rows of its sidebar.
struct AddMacPage: View {
  let page: AddMacPageState
  /// Whether it stands in the sheet for adding a Mac, whose bar has the title.
  var inSheet = false
  /// How many times the person chose to type a Mac's name: each time the field for it takes the keyboard.
  var nameAsks = 0
  /// Whether it shows the field for a Mac's name alone, as the sheet for adding a Mac does once the person chose to
  /// type one.
  var nameOnly = false
  let send: (MobileEvent) -> Void
  @FocusState private var nameFocused: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.xl) {
      if nameOnly {
        byName
      } else {
        if !inSheet {
          Text(page.title)
            .font(Typography.listTitle)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, FormLook.sheet.titleInset)
            .accessibilityAddTraits(.isHeader)
        }
        if let localNetwork = page.localNetwork {
          LocalNetworkNote(note: localNetwork, send: send)
        }
        nearby
        // Each moves as one when what stands over it changes: its words would be at their new place before its card.
        byName
          .geometryGroup()
        if let scan = page.scan {
          FormGroup(look: .sheet, rowsLead: .nothing) { scanRow(scan) }
            .geometryGroup()
        }
        before
          .geometryGroup()
      }
    }
    .frame(maxWidth: SheetLayout.column)
    .padding(.top, Spacing.s)
    // The field alone stands right over the keyboard, the sheet's own margin under it.
    .padding(.bottom, nameOnly ? .zero : Spacing.xl)
    .animation(Motion.strong(Motion.crossFade), value: page.canPairTyped)
    // What the page finds and what keeps it from finding changes in place: the Macs found, Local Network turned off,
    // what to type, the camera's note giving way to the row that scans.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.groups)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.none)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.localNetwork)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.needsTypeHelp)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.scan)
  }

  // The Macs found, to pair with, a row each, under where they were found; or that none is yet, as a row of them.
  @ViewBuilder private var nearby: some View {
    if let none = page.none {
      FormGroup(look: .page, rowsLead: .device) {
        FormRow(symbol: Self.lookSymbol, isDevice: true, title: none.title, detail: none.detail) {
          EmptyView()
        }
        .accessibilityElement(children: .combine)
      }
    }
    ForEach(page.groups) { group in
      FormGroup(title: group.title, look: .page, rowsLead: .device) {
        ForEach(group.macs) { mac in
          FormRow(symbol: mac.symbol, isDevice: true, title: mac.name, detail: mac.detail) {
            Button(page.pair) { send(.main(.open(id: mac.id))) }
              .buttonStyle(.capsule(.primary, .small))
              .disabled(!mac.canOpen)
          }
        }
      }
    }
  }

  private static let lookSymbol = "magnifyingglass"

  // A Mac that wasn't found, by its name or address, typed, with Pair once there is something to pair with.
  private var byName: some View {
    FormGroup(title: page.tailscale, footnote: typeHelp, look: .sheet, rowsLead: .nothing) {
      FormRow {
        TextField(
          page.tailscale,
          text: Binding(get: { page.typed }, set: { send(.typed($0)) }),
          prompt: Text(page.tailscaleExample)
        )
        .rowField()
        .focused($nameFocused)
        .submitLabel(.go)
        .onSubmit { send(.pairTyped) }
      } trailing: {
        if page.canPairTyped {
          Button(page.pair) { send(.pairTyped) }
            .buttonStyle(.capsule(.primary, .small))
            .transition(.opacity)
        }
      }
    }
    .onChange(of: nameAsks, initial: true) { _, asks in
      if asks > 0 {
        nameFocused = true
      }
    }
  }

  // What to type, once what is typed can't be a name or an address; under the field alone from the start, as the sheet
  // it stands in would jump to make room for it, its height changing at once while the keyboard is up.
  private var typeHelp: String? {
    nameOnly || page.needsTypeHelp ? page.typeHelp : nil
  }

  // The row that opens the camera, the keyboard going first; or in its place why Echo can't use it, with Open Settings
  // where the person can turn it on.
  @ViewBuilder private func scanRow(_ scan: AddMacScanState) -> some View {
    if let note = scan.note {
      NoteRow(text: note, action: scan.openSettings.map { FormAction(title: $0) { send(.openSystemSettings) } })
    } else {
      Button {
        nameFocused = false
        send(.scan(.open))
      } label: {
        FormRow {
          Label(scan.scan, systemImage: "qrcode.viewfinder")
        }
        .leadingOn()
        .contentShape(.rect)
      }
      .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
    }
  }

  // What Macs will see this device as, a row that opens where its name is typed, and where a Mac gets Echo, a row that
  // shares the link.
  private var before: some View {
    FormGroup(title: page.before, look: .sheet, rowsLead: .nothing) {
      if let seenAs = page.seenAs {
        Button {
          send(.deviceName)
        } label: {
          FormRow(title: seenAs.title) {
            RowValue(value: seenAs.name)
          }
          .leadingOn()
          .contentShape(.rect)
        }
        .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
      }
      if let link = page.link {
        ShareLink(item: link) {
          linkRow(page.site)
        }
        .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
      }
    }
  }

  // The web address whole, or none where the row is too narrow for it: one made smaller or cut is of no use. VoiceOver
  // reads it either way.
  private func linkRow(_ site: String) -> some View {
    FormRow(title: page.getEcho) {
      ViewThatFits(in: .horizontal) {
        Text(site)
          .lineLimit(1)
        Color.clear
          .frame(width: .zero, height: .zero)
      }
      .font(Typography.rowValue)
      .foregroundStyle(Colors.secondaryLabel)
      .layoutPriority(-1)
      .accessibilityRepresentation {
        Text(site)
      }
    }
    .sharing(page.share)
    .contentShape(.rect)
  }
}

#if DEBUG
  #Preview("Found, none, Local Network off, a name typed and only paired") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.addMacPages, id: \.name) { sample in
          PageScroll(alignment: .top) {
            AddMacPage(page: sample.state) { _ in }
          }
          .frame(width: SheetLayout.column, height: SheetLayout.column)
          .background(Colors.listGround)
          Divider()
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
  }

  #Preview("With the row that scans, and with the camera off, in a narrow room") {
    HStack(spacing: 0) {
      ForEach(PreviewStates.addMacScans, id: \.name) { sample in
        PageScroll(alignment: .top) {
          AddMacPage(page: sample.state) { _ in }
        }
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
        .background(Colors.listGround)
      }
    }
  }

  #Preview("Found, dark, in a narrow room") {
    PageScroll(alignment: .top) {
      AddMacPage(page: PreviewStates.addMacFound) { _ in }
    }
    .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
    .background(Colors.listGround)
    .preferredColorScheme(.dark)
  }
#endif
