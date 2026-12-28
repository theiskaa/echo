import SwiftUI

/// The trackpad's lesson, one step at a time: the dots of its steps and Skip, the step's gesture playing as fingers on
/// the pad (``LessonFigureView``), its line, and that it is only practice. On the pad it fills the pad, its words on
/// the pad's own ink; where no pad has room for it, it is a card of the pad's own surface over the picture's foot, so
/// its words read the same on any picture, its gesture on a small pad of its own. Only Skip takes a touch: a finger on
/// the rest of it is on the trackpad under it, doing the step. A new step fades in where the last stood.
struct TrackpadLessonView: View {
  let lesson: TrackpadLessonState
  let look: TrackpadLessonLayout.Look
  let skip: () -> Void

  var body: some View {
    // The first way that fits the room it has. No word is ever cut or shrunk, and Skip stands first in each, on one
    // line, inside the room.
    ViewThatFits(in: .vertical) {
      ForEach(TrackpadLessonLayout.fits(look), id: \.self) { fit in
        face(fit)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: lesson.gesture)
  }

  /// The lesson stood one way. The card's text goes no larger than it has room for.
  ///
  /// - Parameter fit: The way.
  /// - Returns: The lesson that way.
  @ViewBuilder
  func face(_ fit: LessonFit) -> some View {
    switch look {
    case .pad:
      onPad(fit)
    case .card:
      inCard(fit)
        .dynamicTypeSize(...TrackpadLessonLayout.cardText)
    }
  }

  // On the pad: the dots and Skip at its top, the gesture and the words in the middle of the rest.
  private func onPad(_ fit: LessonFit) -> some View {
    VStack(spacing: TrackpadLessonLayout.gap) {
      top
      VStack(spacing: TrackpadLessonLayout.gap) {
        switch fit.figure {
        case .full:
          playing(framed: false)
            .frame(width: TrackpadLessonLayout.figure.width, height: TrackpadLessonLayout.figure.height)
        case .small:
          playing(framed: false)
            .frame(width: TrackpadLessonLayout.smallFigure.width, height: TrackpadLessonLayout.smallFigure.height)
        case .none:
          EmptyView()
        }
        words(fit.words, alignment: .center)
          .multilineTextAlignment(.center)
      }
      .frame(maxHeight: .infinity)
    }
    .padding(TrackpadLessonLayout.padding)
  }

  // In the card: with room, the gesture on its small pad beside the dots over the whole words, Skip at the top's end;
  // else the dots and Skip over the words, as wide as the card.
  private func inCard(_ fit: LessonFit) -> some View {
    Group {
      if fit.figure == .none {
        VStack(alignment: .leading, spacing: TrackpadLessonLayout.lineGap) {
          top
          words(fit.words, alignment: .leading)
        }
      } else {
        HStack(alignment: .top, spacing: TrackpadLessonLayout.gap) {
          playing(framed: true)
            .frame(width: TrackpadLessonLayout.cardFigure.width, height: TrackpadLessonLayout.cardFigure.height)
          VStack(alignment: .leading, spacing: TrackpadLessonLayout.lineGap) {
            dots
            words(fit.words, alignment: .leading)
          }
          Spacer(minLength: .zero)
          skipButton
        }
      }
    }
    .padding(TrackpadLessonLayout.cardPadding)
    .frame(maxWidth: TrackpadLessonLayout.cardWidth)
    .background {
      // The card takes no touch, so a finger on it moves the pointer.
      RoundedRectangle(cornerRadius: TrackpadLessonLayout.cardCorner, style: .continuous)
        .fill(Colors.padSlab)
        .strokeBorder(Colors.padEdge, lineWidth: ControlLayout.hairline)
        .shadow(color: Colors.padCardShade, radius: TrackpadLessonLayout.cardShadow)
        .allowsHitTesting(false)
    }
    .padding(.horizontal, TrackpadLessonLayout.cardPadding)
  }

  // The dots of the steps, and Skip at the row's end.
  private var top: some View {
    HStack {
      dots
      Spacer(minLength: .zero)
      skipButton
    }
  }

  // The step's gesture, playing; a new one fades in where the last stood.
  private func playing(framed: Bool) -> some View {
    LessonFigureView(gesture: lesson.gesture, framed: framed)
      .id(lesson.gesture)
      .transition(.opacity)
      .allowsHitTesting(false)
  }

  private var dots: some View {
    StepDots(count: lesson.steps, current: lesson.step, label: lesson.progress, tint: Colors.padLink)
      .allowsHitTesting(false)
  }

  // The step's line, whole or short, and the note that it is only practice where it has room, in the pad's own ink,
  // each at its full size and height, never cut. To VoiceOver they are one, the whole line and the note, and they take
  // no touch.
  private func words(_ words: LessonFit.Words, alignment: HorizontalAlignment) -> some View {
    VStack(alignment: alignment, spacing: TrackpadLessonLayout.lineGap) {
      EvenWords(words == .whole ? lesson.line : lesson.short)
        .font(Typography.headline)
        .foregroundStyle(Colors.padInk)
      if words != .least {
        EvenWords(lesson.note)
          .font(Typography.caption)
          .foregroundStyle(Colors.padInkSoft)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .id(lesson.gesture)
    .transition(.opacity)
    .allowsHitTesting(false)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(lesson.line)
    .accessibilityHint(lesson.note)
  }

  // Skip, taking a finger's touch about its word and only the word's room in the row. The button itself is that large,
  // as a touch past a button's edges goes to the picture's own view under the lesson, whatever its content shape.
  private var skipButton: some View {
    skipWord
      .hidden()
      .overlay {
        Button(action: skip) {
          skipWord
            .frame(minWidth: TrackpadLessonLayout.skipTouch, minHeight: TrackpadLessonLayout.skipTouch)
            .contentShape(.rect)
        }
        .foregroundStyle(Colors.padLink)
        .buttonStyle(.borderless)
      }
  }

  private var skipWord: some View {
    Text(lesson.skip)
      .font(Typography.small.weight(.semibold))
      .lineLimit(1)
      .fixedSize()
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
              TrackpadSurface()
            }
        }
      }
      .padding()
      .background(Colors.page)
    }
  }

  #Preview("In the card over the picture") {
    TrackpadLessonView(lesson: PreviewStates.trackpadLessons[2], look: .card) {}
      .sampleOver(PreviewStates.wallpaper)
  }
#endif
