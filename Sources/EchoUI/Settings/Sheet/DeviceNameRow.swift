import SwiftUI

/// This device's name at the top of Settings on iOS, changed where it stands: the device's icon on its tile and the
/// name as a field. A tap anywhere on the row starts the change, Done on the keyboard keeps what the field holds, as
/// anything that takes the keyboard from it does, and Esc on a keyboard puts the name back; emptied, it shows the
/// device's own name, which is its name again. While it is changed, the round button at its end empties it. The field
/// has the keyboard exactly while the name is changed, so a change begun elsewhere, as from the page for adding a Mac,
/// brings the keyboard up here.
struct DeviceNameRow: View {
  let state: DeviceNameState
  /// The field took the keyboard.
  let begin: () -> Void
  /// The name as typed.
  let change: (String) -> Void
  /// The change ended: whether what the field holds is kept.
  let end: (Bool) -> Void
  @Environment(\.formLook) private var look
  @FocusState private var focused: Bool
  // How much the rows' tiles have grown with text, which its tile grows by too, so the two stay in line.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    HStack(spacing: look.tileGap) {
      Tile(
        symbol: state.symbol,
        side: look.tile * tileScale,
        iconSize: look.tile * FormLook.deviceSymbolShare * tileScale
      )
      TextField(state.own, text: Binding(get: { state.name }, set: { change($0) }))
        .font(Typography.headline)
        .focused($focused)
        .submitLabel(.done)
        .autocorrectionDisabled()
        .onSubmit { focused = false }
        .onKeyPress(.escape) {
          end(false)
          return .handled
        }
        .accessibilityLabel(state.label)
      if state.showsClear {
        Button {
          change("")
        } label: {
          Image(systemName: "xmark.circle.fill")
            .font(Typography.body)
            .foregroundStyle(Colors.secondaryLabel)
            .frame(width: look.rowHeight, height: look.rowHeight, alignment: .trailing)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // The button takes a touch as tall as a row, and none of this row's height, so the row stands still as it
        // comes and goes.
        .padding(.vertical, -look.rowHeight / 2)
        .accessibilityLabel(state.clear)
      }
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
    // The field takes a touch on its line of text alone, so the row takes the rest for it.
    .contentShape(Rectangle())
    .onTapGesture { focused = true }
    .onChange(of: focused) { _, has in
      focusMoved(has)
    }
    .onChange(of: state.isEditing, initial: true) { _, editing in
      focused = editing
    }
  }

  // The keyboard came to the field, which starts the change unless one begun elsewhere brought it; or it left while
  // the name was changed, which keeps what the field holds. Once the change has ended, the keyboard only follows it,
  // and keeping then would end a change of a Mac's name begun since.
  private func focusMoved(_ has: Bool) {
    switch (has, state.isEditing) {
    case (false, true): end(true)
    case (true, false): begin()
    case (true, true), (false, false): break
    }
  }
}

#if DEBUG
  #Preview("This iPhone's name, at rest and being changed, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        FormGroup(footnote: PreviewStates.mobileSettings.device.footnote, look: .sheet) {
          DeviceNameRow(state: PreviewStates.mobileSettings.device, begin: {}, change: { _ in }, end: { _ in })
        }
        FormGroup(look: .sheet) {
          DeviceNameRow(
            state: PreviewStates.mobileSettingsDeviceEditing.device,
            begin: {},
            change: { _ in },
            end: { _ in }
          )
        }
      }
      .sampleColumn(on: Colors.listGround)
    }
  }
#endif
