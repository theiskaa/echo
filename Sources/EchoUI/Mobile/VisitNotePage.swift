import SwiftUI

/// A visit's note on the page on iOS, while it has no picture: connecting, with Echo's mark and its rings, or a
/// message, with the Mac and what happened on its corner; under either the title and its line, then what the message
/// has under them, a code, a wait or the buttons that lead on, and a help line. It is one note in one place
/// (``NoteStand``): as connecting gives way to how it ended, and Try Again brings connecting back, the figure changes
/// in its room, the words cross-fade, and what is under them fades in or out below, all on one move, so nothing above
/// the words moves. With Reduce Motion it only fades. It scrolls where it is taller than its room.
struct VisitNotePage: View {
  let note: ViewerMessage
  /// What it stands on, which the badge's ring is drawn in.
  let ground: Color
  let send: (ViewerEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { room in
      ScrollView {
        VisitNoteLayout(room: room.size.height) {
          figure
            .frame(width: ViewerLayout.noteFigure, height: ViewerLayout.noteFigure)
            .padding(.bottom, MainLayout.connectingGap)
          words
        }
        .frame(maxWidth: ViewerLayout.messageWidth)
        .padding(.horizontal, Spacing.xl)
        .frame(maxWidth: .infinity)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .multilineTextAlignment(.center)
    .animation(reduceMotion ? Motion.reduced : Motion.strong(Motion.cardReshape), value: note)
    .modifier(MessageEscape(escape: note.escape, send: send))
  }

  // Echo's mark while connecting, else the Mac with what happened on its corner, each in the middle of one room.
  @ViewBuilder private var figure: some View {
    ZStack {
      if note.isBusy {
        EchoRings()
          .transition(swap)
      } else if let device = note.device {
        DeviceBadge(device: device, badge: note.badge, figure: .message, ground: ground)
          .transition(swap)
      }
    }
  }

  private var words: some View {
    VStack(spacing: 0) {
      Text(note.title)
        .font(Typography.stateTitle)
        .contentTransition(.opacity)
        .accessibilityAddTraits(.isHeader)
      Text(note.body)
        .font(Typography.body)
        .lineSpacing(Typography.bodyLeading)
        .foregroundStyle(.secondary)
        .contentTransition(.opacity)
        .padding(.top, ViewerLayout.bodyGap)
      MessageTail(message: note, send: send)
    }
    .fixedSize(horizontal: false, vertical: true)
  }

  // A figure giving way to the other: it fades as it shrinks a little, and the other grows from a little under its size
  // as it fades in; with Reduce Motion they only fade.
  private var swap: AnyTransition {
    let grows = ScaleTransition(Motion.markFrom)
      .combined(with: OpacityTransition())
    return reduceMotion ? AnyTransition(.opacity) : AnyTransition(grows)
  }
}

#if DEBUG
  #Preview("Connecting, can't reach and still connecting, light and dark") {
    LightAndDark {
      HStack(spacing: 0) {
        ForEach([PreviewStates.connecting, PreviewStates.cantReach, PreviewStates.stillConnecting], id: \.title) {
          VisitNotePage(note: $0, ground: Palette.page) { _ in }
            .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
            .background(Palette.page)
        }
      }
    }
  }
#endif
