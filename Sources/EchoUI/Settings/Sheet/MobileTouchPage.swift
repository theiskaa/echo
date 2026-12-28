import SwiftUI

/// Touch in Settings on iOS, in three groups of plain rows. Pointing: how fingers point on a Mac the person picked no
/// way for, Trackpad, Touch or Automatically, as tiles, and under them one line, what the chosen one does, which
/// changes as another is chosen, then the Macs with their own way, each a row that opens its page. Trackpad: how fast
/// Trackpad mode's pointer goes, as a slider, Left Hand, which stands the pad's corner on its left, and Dragging, when
/// a drag drops. Help: the row that opens the gestures on the Mac's picture, and the one that plays the trackpad's
/// lesson again. The page's accent is what is chosen and what is on.
struct MobileTouchPage: View {
  let state: MobileTouchSettingsState
  let title: String
  let send: (SettingsSheetEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.pointingTitle, footnote: state.pointingFootnote, look: .sheet, rowsLead: .nothing) {
        PointingTiles(state: state.pointing, chosenDoes: state.pointingLine) { send(.pointing($0)) }
          .padding(PointingLayout.choiceInset)
        FormRow {
          StateSlot(value: state.pointingLine, alignment: .leading) { line in
            Text(line)
              .font(Typography.small)
              .foregroundStyle(Colors.secondaryLabel)
              .fixedSize(horizontal: false, vertical: true)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
        // The chosen tile says it.
        .accessibilityHidden(true)
        ForEach(state.macs) { mac in
          if let menu = mac.menu {
            MenuRow(row: menu) { send(.macPointing(mac.id, $0)) }
          } else {
            ValueWayRow(title: mac.name, value: mac.way) { send(.mac(mac.page)) }
          }
        }
      }
      FormGroup(title: state.trackpadTitle, look: .sheet, rowsLead: .nothing) {
        SliderRow(row: state.trackingSpeed) { send(.trackingSpeed($0)) }
        SwitchRow(row: state.leftHanded) { send(.leftHanded($0)) }
        MenuRow(row: state.dragging) { send(.dragging($0)) }
      }
      FormGroup(title: state.helpTitle, footnote: state.lessonFootnote, look: .sheet, rowsLead: .nothing) {
        PageLink(page: MobileSettingsPage.gestures, title: state.gestures)
        ActionRow(title: state.playLesson) { send(.showLesson) }
      }
    }
    // The line's row and the groups under it move as its words give way.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: state.pointingLine)
  }
}

#if DEBUG
  #Preview("Trackpad chosen, light and dark") {
    LightAndDark {
      NavigationStack {
        MobileTouchPage(state: PreviewStates.mobileSettings.touch, title: "Touch") { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.sheetHeight)
    }
  }
#endif
