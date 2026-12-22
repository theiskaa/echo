import SwiftUI

/// One part of the keys row in Customize Keys, a row of its group: its name and what it is at the leading edge, and its
/// keys beside them, in as many lines as they take, each given with half the gap round it
/// (``KeyRowLayout/editorReach``), so a key let go between two lands on one of them. The name stands level with the
/// first line of keys. At the accessibility text sizes, where the name would break inside a word beside them, the keys
/// go under it.
struct KeyRowEditorPart<Keys: View>: View {
  let title: String
  let footnote: String
  @ViewBuilder let keys: Keys
  @Environment(\.formLook) private var look
  @Environment(\.dynamicTypeSize) private var textSize
  @ScaledMetric(relativeTo: .body) private var label = KeyRowLayout.editorLabel

  var body: some View {
    layout {
      VStack(alignment: .leading, spacing: look.detailGap) {
        Text(title)
          .font(look.name)
          .fontWeight(.semibold)
        Text(footnote)
          .font(look.detail)
          .foregroundStyle(.secondary)
      }
      .frame(width: keysUnder ? nil : label, alignment: .leading)
      .frame(minHeight: keysUnder ? nil : KeyRowLayout.editorTile)
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.isHeader)
      FlowLayout(spacing: 0) {
        keys
      }
      .padding(-KeyRowLayout.editorReach)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(look.rowInset)
    .contentShape(Rectangle())
  }

  private var keysUnder: Bool {
    ControlLayout.controlMayGoUnder(at: textSize)
  }

  private var layout: AnyLayout {
    keysUnder
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
      : AnyLayout(HStackLayout(alignment: .top, spacing: FormLook.rowGap))
  }
}

#if DEBUG
  #Preview("The left card full, the middle's keys on two lines with room for one more, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet, rowsLead: .nothing) {
        ForEach(PreviewStates.keyRowEditor.parts, id: \.part) { part in
          KeyRowEditorPart(title: part.title, footnote: part.footnote) {
            ForEach(part.rows) { row in
              KeyTile(cap: row.cap)
                .padding(KeyRowLayout.editorReach)
            }
            if part.takesMore {
              KeyPlace()
                .padding(KeyRowLayout.editorReach)
            }
          }
        }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
