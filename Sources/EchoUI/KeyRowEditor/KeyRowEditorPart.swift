import SwiftUI

/// One part of the keys row in Customize Keys, a row of its group: its name and what it is at the leading edge, and its
/// keys beside them, in as many lines as they take. The name stands level with the first line of keys. In a column, as
/// a side of full screen, and at the accessibility text sizes, where the name would break inside a word beside them,
/// the keys go under it. Under the part's own keys stand the ones of its card that stay.
struct KeyRowEditorPart<Keys: View, Stays: View>: View {
  let title: String
  let footnote: String
  /// How many keys are the part's own, so one from elsewhere over it is known (``KeyTilesLayout``).
  let own: Int
  /// Whether it is a column beside another part.
  var isColumn = false
  @ViewBuilder let keys: Keys
  @ViewBuilder let stays: Stays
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
          .foregroundStyle(Colors.secondaryLabel)
      }
      .frame(width: keysUnder ? nil : label, alignment: .leading)
      .frame(minHeight: keysUnder ? nil : KeyRowLayout.editorTile)
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.isHeader)
      VStack(alignment: .leading, spacing: KeyRowLayout.editorGap) {
        KeyTilesLayout(own: own) {
          keys
        }
        stays
      }
    }
    .padding(look.rowInset)
    .contentShape(Rectangle())
  }

  private var keysUnder: Bool {
    isColumn || ControlLayout.controlMayGoUnder(at: textSize)
  }

  private var layout: AnyLayout {
    keysUnder
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
      : AnyLayout(HStackLayout(alignment: .top, spacing: FormLook.rowGap))
  }
}

extension KeyRowEditorPart where Stays == EmptyView {
  /// Creates a part whose keys are all its own.
  init(title: String, footnote: String, own: Int, @ViewBuilder keys: () -> Keys) {
    self.init(title: title, footnote: footnote, own: own, keys: keys) {
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("The left card full, the middle's keys on two lines with room for one more, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet, rowsLead: .nothing) {
        ForEach(PreviewStates.keyRowEditor.parts, id: \.part) { part in
          KeyRowEditorPart(title: part.title, footnote: part.footnote, own: part.rows.count) {
            ForEach(part.rows) { row in
              KeyTile(cap: row.cap)
            }
            if part.takesMore {
              KeyPlace()
            }
          }
        }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
