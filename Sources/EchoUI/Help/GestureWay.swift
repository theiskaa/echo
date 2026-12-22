import SwiftUI

/// One way of pointing's gestures in Help › Gestures: groups named for where the gestures are made, each row what the
/// person wants at its leading edge and what their fingers do, quietly, at its trailing one, or under it where the two
/// don't fit side by side; then the way to the trackpad's lesson, where the way has one; and last the longer ways and
/// what the glass doesn't do, a sentence a row. VoiceOver reads a gesture as one: "Right Click, Tap with two fingers".
struct GestureWay: View {
  let way: GestureWayState
  let look: FormLook
  /// Asks for the trackpad's lesson again.
  let again: () -> Void

  var body: some View {
    ForEach(way.groups, id: \.title) { group in
      FormGroup(title: group.title, look: look, rowsLead: .nothing) {
        ForEach(group.rows, id: \.want) { row in
          FormRow(title: row.want) {
            Text(row.fingers)
              .font(Typography.rowValue)
              .foregroundStyle(.secondary)
          }
          .endingWide()
          .accessibilityElement(children: .combine)
        }
      }
    }
    if let lesson = way.lesson {
      LessonAgainGroup(state: lesson, look: look, again: again)
    }
    FormGroup(look: look) {
      ForEach(way.notes, id: \.self) { note in
        NoteRow(text: note)
      }
    }
  }
}

#if DEBUG
  #Preview("Trackpad's and Touch's, light and dark") {
    LightAndDark(alignment: .top) {
      HStack(alignment: .top, spacing: 0) {
        ForEach([PreviewStates.gestures.trackpad, PreviewStates.gestures.touch], id: \.name) { way in
          VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
            GestureWay(way: way, look: .sheet) {}
          }
          .sampleColumn(on: Colors.page)
        }
      }
    }
  }
#endif
