import SwiftUI

/// The trackpad's lesson, one step at a time: the dots of its steps and Skip, the step's gesture playing as fingers on
/// the pad (``LessonFigureView``), its line, and that it is only practice. On the pad it fills the pad, its words on
/// the pad's own ink; where no pad has room for it, it is a card of the pad's own surface over the picture's foot, so
/// its words read the same on any picture, its gesture on a small pad of its own. Only Skip takes a touch: a finger on
/// the rest of it is on the trackpad under it, doing the step. A new step fades in where the last stood.
struct TrackpadLessonView: View {
  /// Where it stands.
  enum Look: Equatable {
    /// On the pad, filling it.
    case pad
    /// In a card over the picture's foot.
    case card
  }

  let lesson: TrackpadLessonState
  let look: Look
  let skip: () -> Void

  var body: some View {
    // The first that fits the room it has: the gesture at its full size, then smaller, then none, its words shrinking
    // as far as they may. Skip stands first in each, so it never goes past the room's edge.
    ViewThatFits(in: .vertical) {
      switch look {
      case .pad:
        onPad(figure: TrackpadLessonLayout.figure)
        onPad(figure: TrackpadLessonLayout.smallFigure)
        onPad(figure: nil)
      case .card:
        inCard(figure: true)
        inCard(figure: false)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: lesson.gesture)
  }

  // On the pad: the dots and Skip at its top, the gesture and the words in the middle of the rest.
  private func onPad(figure: CGSize?) -> some View {
    VStack(spacing: TrackpadLessonLayout.gap) {
      HStack {
        dots
        Spacer(minLength: .zero)
        skipButton
      }
      VStack(spacing: TrackpadLessonLayout.gap) {
        if let figure {
          playing(framed: false)
            .frame(width: figure.width, height: figure.height)
        }
        words(alignment: .center, shrinks: figure == nil)
          .multilineTextAlignment(.center)
      }
      .frame(maxHeight: .infinity)
    }
    .padding(TrackpadLessonLayout.padding)
  }

  // In the card: the gesture on its small pad where it has room, the dots over the words, Skip at the top's end.
  private func inCard(figure: Bool) -> some View {
    HStack(alignment: .top, spacing: TrackpadLessonLayout.gap) {
      if figure {
        playing(framed: true)
          .frame(width: TrackpadLessonLayout.cardFigure.width, height: TrackpadLessonLayout.cardFigure.height)
      }
      VStack(alignment: .leading, spacing: TrackpadLessonLayout.lineGap) {
        dots
        words(alignment: .leading, shrinks: !figure)
      }
      Spacer(minLength: .zero)
      skipButton
    }
    .padding(TrackpadLessonLayout.cardPadding)
    .frame(maxWidth: TrackpadLessonLayout.cardWidth)
    .background {
      // The card takes no touch, so a finger on it moves the pointer.
      RoundedRectangle(cornerRadius: TrackpadLessonLayout.cardCorner, style: .continuous)
        .fill(Palette.padTop)
        .strokeBorder(Palette.padEdge, lineWidth: ControlLayout.hairline)
        .shadow(color: Palette.padShade, radius: TrackpadLessonLayout.cardShadow)
        .allowsHitTesting(false)
    }
    .padding(.horizontal, TrackpadLessonLayout.cardPadding)
  }

  // The step's gesture, playing; a new one fades in where the last stood.
  private func playing(framed: Bool) -> some View {
    LessonFigureView(gesture: lesson.gesture, framed: framed)
      .id(lesson.gesture)
      .transition(.opacity)
      .allowsHitTesting(false)
  }

  private var dots: some View {
    StepDots(count: lesson.steps, current: lesson.step, label: lesson.progress, tint: Palette.padLink)
      .allowsHitTesting(false)
  }

  // The step's line and the note that it is only practice, in the pad's own ink: wrapped whole, or, where nothing
  // else fits, shrunk as far as they may into the room left. To VoiceOver they are one, and they take no touch.
  private func words(alignment: HorizontalAlignment, shrinks: Bool) -> some View {
    Group {
      if shrinks {
        lines(alignment)
          .minimumScaleFactor(TrackpadLessonLayout.leastText)
      } else {
        lines(alignment)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .id(lesson.gesture)
    .transition(.opacity)
    .allowsHitTesting(false)
    .accessibilityElement(children: .combine)
  }

  private func lines(_ alignment: HorizontalAlignment) -> some View {
    VStack(alignment: alignment, spacing: TrackpadLessonLayout.lineGap) {
      Text(lesson.line)
        .font(Typography.headline)
        .foregroundStyle(Palette.padInk)
      Text(lesson.note)
        .font(Typography.caption)
        .foregroundStyle(Palette.padInkSoft)
    }
  }

  private var skipButton: some View {
    Button(action: skip) {
      Text(lesson.skip)
        .contentShape(ControlTouch.mark)
    }
    .font(Typography.small.weight(.semibold))
    .foregroundStyle(Palette.padLink)
    .buttonStyle(.borderless)
  }
}

#if DEBUG
  #Preview("Each step on the pad, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.m) {
        ForEach(PreviewStates.trackpadLessons, id: \.gesture) { lesson in
          TrackpadLessonView(lesson: lesson, look: .pad) {}
            .frame(width: PreviewStates.phoneWidth, height: TrackpadLessonLayout.roomy * 1.5)
            .background {
              TrackpadSurface(presses: 0)
            }
        }
      }
      .padding()
      .background(Palette.page)
    }
  }

  #Preview("In the card over the picture") {
    TrackpadLessonView(lesson: PreviewStates.trackpadLessons[2], look: .card) {}
      .padding(Spacing.l)
      .background(PreviewStates.wallpaper)
  }
#endif
