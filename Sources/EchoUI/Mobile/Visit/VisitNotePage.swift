import SwiftUI

/// A visit's note on the page on iOS, while it has no picture: connecting, with Echo's mark and its rings, or a
/// message, with the Mac and what happened on its corner; under either the message's words (``MessageWords``), its
/// title a heading. It is one note in one place (``NoteStand``): as connecting gives way to how it ended, and Try Again
/// brings connecting back, the figure changes in its room, the words cross-fade, and what is under them fades in or out
/// below, all on one move, so nothing above the words moves. With Reduce Motion it only fades. It scrolls where it is
/// taller than its room, and stands above a fold across the room. A locked Mac's words stand beside its password field
/// on a phone held sideways, where the keyboard leaves a strip, and either side of a fold down the middle.
struct VisitNotePage: View {
  let note: ViewerMessage
  /// What it stands on, which the badge's ring is drawn in.
  let ground: Color
  let send: (ViewerEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.verticalSizeClass) private var heightClass
  // Kept here, as turning the phone puts the field elsewhere on the page; let go of once the field goes.
  @State private var draft = ""

  var body: some View {
    GeometryReader { room in
      ScrollView {
        stand(in: room)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .environment(\.unlockDraft, $draft)
    .onChange(of: note.unlock == nil) { _, gone in
      if gone {
        draft = ""
      }
    }
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: note)
    .modifier(MessageEscape(escape: note.escape, send: send))
  }

  // Over its tail, in the room above any fold across it; or, at a locked Mac in a short room or across a fold down the
  // middle, beside its field.
  @ViewBuilder private func stand(in room: GeometryProxy) -> some View {
    let divisions = room.reserved(divisionsOnly: true)
    if let unlock = note.unlock, ViewerLayout.unlockBeside(compactHeight: heightClass == .compact, divisions: divisions)
    {
      beside(unlock, room: room.size, divisions: divisions)
    } else {
      VisitNoteLayout(room: ViewerLayout.noteRoom(room.size.height, clear: divisions)) {
        figure
          .frame(width: ViewerLayout.noteFigure, height: ViewerLayout.noteFigure)
          .padding(.bottom, MainLayout.connectingGap)
        words
      }
      .multilineTextAlignment(.center)
      .frame(maxWidth: ViewerLayout.messageWidth)
      .padding(.horizontal, Spacing.xl)
      .frame(maxWidth: .infinity)
    }
  }

  // The Mac with its words beside it at the leading edge, so they take no more height than the strip a phone held
  // sideways leaves over its keyboard, and the field beside them; each as wide as the other, so a fold in the middle
  // falls in the gap between them.
  private func beside(_ unlock: UnlockEntry, room: CGSize, divisions: [CGRect]) -> some View {
    HStack(spacing: ViewerLayout.unlockBesideGap(clear: divisions)) {
      HStack(spacing: Spacing.l) {
        figure
        MessageWords(message: note, heading: true, alignment: .leading, tail: false, send: send)
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: ViewerLayout.unlockBesideColumn, alignment: .leading)
      UnlockField(entry: unlock, send: send)
        .frame(maxWidth: ViewerLayout.unlockBesideColumn)
    }
    .padding(.horizontal, Spacing.xl)
    .frame(maxWidth: .infinity, minHeight: room.height)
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

  // The words move as one: each line on its own slid its title over the line under it as the page came in.
  private var words: some View {
    MessageWords(message: note, heading: true, send: send)
      .fixedSize(horizontal: false, vertical: true)
      .geometryGroup()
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
          VisitNotePage(note: $0, ground: Colors.page) { _ in }
            .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
            .background(Colors.page)
        }
      }
    }
  }

  #Preview("A locked Mac on a phone held sideways, ready and still locked, light and dark") {
    LightAndDark {
      VStack(spacing: 0) {
        VisitNotePage(note: PreviewStates.lockedUnlock, ground: Colors.page) { _ in }
          .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth / 2)
        VisitNotePage(note: PreviewStates.lockedUnlockStill, ground: Colors.page) { _ in }
          .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth / 2)
      }
      .environment(\.verticalSizeClass, .compact)
      .background(Colors.page)
    }
  }
#endif
