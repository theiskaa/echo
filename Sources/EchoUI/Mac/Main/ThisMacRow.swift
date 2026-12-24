import SwiftUI

/// This Mac at the sidebar's top: its tile, its name, whether it is shared, and the switch; under it the Mac using it
/// with Stop, what this Mac needs and any problem, each in full with the button that fixes it. A double-click on its
/// name or Rename in its menu renames it in place; Edit Name and Icon… opens the editor beside it.
struct ThisMacRow: View {
  let thisMac: ThisMacState
  let editor: MacEditorState?
  /// "Rename" and "Edit Name and Icon…", in its menu.
  let rename: String
  let editLook: String
  let send: (MainWindowEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: MainLayout.rowGap) {
      HStack(spacing: MainLayout.iconGap) {
        Tile(symbol: thisMac.symbol)
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          name
            .truncationMode(.middle)
          Text(thisMac.line)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        Toggle(thisMac.shareLabel, isOn: Binding(get: { thisMac.isSharing }, set: { send(.panel(.share($0))) }))
          .toggleStyle(.switch)
          .controlSize(.small)
          .labelsHidden()
          .disabled(!thisMac.canShare)
      }
      .padding(.horizontal, MainLayout.rowInset)
      .frame(height: MainLayout.rowHeight)
      .contentShape(Rectangle())
      .macEditing(editor, for: .thisMac, rename: rename, editLook: editLook, send: sendMain)
      if let person = thisMac.person {
        ThisMacPersonRow(person: person) { send(.panel($0)) }
      }
      ForEach(thisMac.callouts, id: \.title) { callout in
        PanelCalloutView(callout: callout) { send(.panel($0)) }
      }
      if let problem = thisMac.problemLine {
        Label {
          Text(problem)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
          Image(systemName: "exclamationmark.triangle.fill")
            .foregroundStyle(Colors.waiting)
        }
        .font(Typography.caption)
        .padding(.horizontal, MainLayout.rowInset)
      }
    }
  }

  @ViewBuilder private var name: some View {
    if let editor, editor.shows(.thisMac, at: .inPlace) {
      MacRenameField(editor: editor) { sendMain(.editor($0)) }
    } else {
      Text(thisMac.name)
        .font(Typography.name)
        .onTapGesture(count: 2) { sendMain(.edit(.thisMac, .inPlace)) }
    }
  }

  private func sendMain(_ event: MainEvent) {
    send(.main(event))
  }
}

#if DEBUG
  @MainActor
  private func row(_ thisMac: ThisMacState, editor: MacEditorState? = nil) -> ThisMacRow {
    let sidebar = PreviewStates.sidebarHome
    return ThisMacRow(thisMac: thisMac, editor: editor, rename: sidebar.rename, editLook: sidebar.editLook) { _ in }
  }

  #Preview("Shared, used, needing a fix, and renamed in place") {
    VStack(spacing: Spacing.l) {
      row(PreviewStates.thisMacShared)
      row(PreviewStates.thisMacUsed)
      row(PreviewStates.thisMacNeedsRecording)
      row(PreviewStates.thisMacCantStart)
      row(PreviewStates.thisMacShared, editor: PreviewStates.editorThisMacInPlace)
    }
    .sampleSidebar()
  }

  #Preview("Not shared, and watched only, dark") {
    VStack(spacing: Spacing.l) {
      row(PreviewStates.thisMacNotShared)
      row(PreviewStates.thisMacCantControl)
    }
    .sampleSidebar()
    .preferredColorScheme(.dark)
  }
#endif
