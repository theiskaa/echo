import SwiftUI

/// What stands over a visit's note: Echo's mark with its rings while connecting, else the Mac the note is about, where
/// it has one, each in the middle of its room, so the one takes the other's place.
struct NoteFigure: View {
  let note: ViewerMessage
  /// What happened, on the Mac's corner; nil where the title and the bar say it.
  let badge: ViewerBadge?
  /// The sizes the Mac is drawn at.
  let figure: DeviceFigure
  /// What it stands on, which the badge's ring is drawn in too.
  let ground: Color
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack {
      if note.isBusy {
        EchoRings()
          .transition(swap)
      } else if let device = note.device {
        DeviceBadge(device: device, badge: badge, figure: figure, ground: ground)
          .transition(swap)
      }
    }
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
  #Preview("Connecting, and a Mac with what happened, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.xl) {
        ForEach([PreviewStates.connecting, PreviewStates.matched, PreviewStates.ended], id: \.title) { note in
          NoteFigure(note: note, badge: note.badge, figure: .message, ground: Colors.card)
            .frame(width: ViewerLayout.noteFigure, height: ViewerLayout.noteFigure)
        }
      }
      .sampleOver(Colors.card)
    }
  }
#endif
