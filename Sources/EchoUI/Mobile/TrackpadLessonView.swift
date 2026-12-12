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
    face
      .animation(Motion.strong(Motion.crossFade), value: lesson.gesture)
  }

  @ViewBuilder private var face: some View {
    switch look {
    case .pad:
      VStack(spacing: TrackpadLessonLayout.gap) {
        HStack {
          dots
          Spacer(minLength: .zero)
          skipButton
        }
        Spacer(minLength: .zero)
        LessonFigureView(gesture: lesson.gesture)
          .frame(width: TrackpadLessonLayout.figure.width, height: TrackpadLessonLayout.figure.height)
          .id(lesson.gesture)
          .transition(.opacity)
          .allowsHitTesting(false)
        words(alignment: .center)
          .multilineTextAlignment(.center)
        Spacer(minLength: .zero)
      }
      .padding(TrackpadLessonLayout.padding)
    case .card:
      HStack(spacing: TrackpadLessonLayout.gap) {
        LessonFigureView(gesture: lesson.gesture, framed: true)
          .frame(width: TrackpadLessonLayout.cardFigure.width, height: TrackpadLessonLayout.cardFigure.height)
          .id(lesson.gesture)
          .transition(.opacity)
          .allowsHitTesting(false)
        VStack(alignment: .leading, spacing: TrackpadLessonLayout.lineGap) {
          dots
          words(alignment: .leading)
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
  }

  private var dots: some View {
    StepDots(count: lesson.steps, current: lesson.step, label: lesson.progress, tint: Palette.padLink)
      .allowsHitTesting(false)
  }

  // The step's line and the note that it is only practice, in the pad's own ink.
  private func words(alignment: HorizontalAlignment) -> some View {
    VStack(alignment: alignment, spacing: TrackpadLessonLayout.lineGap) {
      Text(lesson.line)
        .font(Typography.headline)
        .foregroundStyle(Palette.padInk)
      Text(lesson.note)
        .font(Typography.caption)
        .foregroundStyle(Palette.padInkSoft)
    }
    .fixedSize(horizontal: false, vertical: true)
    .id(lesson.gesture)
    .transition(.opacity)
    .allowsHitTesting(false)
    .accessibilityElement(children: .combine)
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
