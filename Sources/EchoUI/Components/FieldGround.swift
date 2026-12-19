import SwiftUI

/// What a name's field stands on, in place in its row and in the editor alike: the control face with a hairline, in
/// small rounded corners.
struct FieldGround: View {
  var body: some View {
    RoundedRectangle(cornerRadius: Radius.field)
      .fill(Colors.segment)
      .strokeBorder(Colors.controlStroke, lineWidth: ControlLayout.hairline)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      Text(PreviewStates.editorNamed.name)
        .font(Typography.name)
        .padding(EditorLayout.renameInset)
        .background(FieldGround())
        .padding(Spacing.l)
        .background(Colors.groundRecessed)
    }
  }
#endif
