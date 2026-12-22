import SwiftUI

/// The home on iOS while this device knows no Mac: the title and what pairing gives, then what to do on the Mac in two
/// numbered steps, and at the foot why the camera can't scan, with Open Settings where the person can change that. The
/// bar over it has Echo's mark, so it shows none of its own. Under the steps it says while a look is under way, in a
/// place kept while no Mac is found, so a look starting or ending moves nothing.
/// It takes the whole height it is given, its words standing above the middle, over ``HomeFirstActions`` at the
/// window's foot; in a low, wide room, as on a phone held sideways, its words stand beside the steps instead, those
/// buttons under them, so all is in sight at once.
struct HomeEmpty: View {
  let empty: HomeEmptyState
  /// Whether why the camera can't scan shows: not where the page for adding a Mac, which says so, shows beside the
  /// home.
  let notes: Bool
  /// The buttons under its words, which then stand beside its steps rather than over them; nil where the window's foot
  /// has them.
  var beside: HomeFirstActions?
  /// That a look is under way, said under the steps; nil while none is.
  var looking: String?
  /// Whether the place under the steps that says a look is under way is kept: while no Mac is found nearby, so the
  /// look starting and ending moves nothing.
  var holdsLooking = false
  let send: (MobileEvent) -> Void

  var body: some View {
    if let beside {
      HStack(spacing: Spacing.xxxl) {
        VStack(spacing: Spacing.l) {
          intro
          beside
        }
        .frame(width: HomeLayout.emptyBeside)
        // VoiceOver reads the words first, as it does with them over the steps, though the steps start higher.
        .accessibilitySortPriority(1)
        VStack(spacing: Spacing.l) {
          steps
          cameraNote
          lookingSlot
        }
      }
      .accessibilityElement(children: .contain)
    } else {
      VStack(spacing: .zero) {
        Spacer(minLength: .zero)
        VStack(spacing: Spacing.xl) {
          intro
          steps
          lookingSlot
        }
        // Twice the room over the words, so they stand above the middle.
        Spacer(minLength: .zero)
        Spacer(minLength: .zero)
        cameraNote
          .padding(.top, Spacing.xl)
      }
    }
  }

  // The title and the line under it, centred.
  private var intro: some View {
    VStack(spacing: Spacing.s) {
      Text(empty.title)
        .font(Typography.introTitle)
        .accessibilityAddTraits(.isHeader)
      Text(empty.detail)
        .font(Typography.body)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
  }

  // What to do on the Mac, a numbered row each.
  private var steps: some View {
    FormGroup(look: .page, rowsLead: .icon) {
      ForEach(Array(empty.steps.enumerated()), id: \.offset) { index, step in
        HomeStep(number: index + 1, text: step)
      }
    }
  }

  // That a look is under way, in the place kept for it under the steps.
  @ViewBuilder private var lookingSlot: some View {
    if holdsLooking {
      StateSlot(value: looking) { looking in
        if let looking {
          LookingRow(title: looking)
        }
      }
      .frame(maxWidth: .infinity, minHeight: ControlLayout.macRow)
    }
  }

  // Why the camera can't scan, with Open Settings where the person can change that.
  @ViewBuilder private var cameraNote: some View {
    if notes, let note = empty.note {
      FormGroup(look: .page) {
        NoteRow(text: note, action: empty.openSettings.map { FormAction(title: $0) { send(.openSystemSettings) } })
      }
      .fixedSize(horizontal: false, vertical: true)
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      HomeEmpty(empty: PreviewStates.homeEmpty, notes: true) { _ in }
        .padding()
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
        .background(Colors.listGround)
    }
  }

  #Preview("Held sideways, its words beside its steps and buttons") {
    HomeEmpty(
      empty: PreviewStates.homeEmpty,
      notes: true,
      beside: HomeFirstActions(add: PreviewStates.homeScanCode, other: PreviewStates.homeEmpty.other) { _ in }
    ) { _ in }
    .padding()
    .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth)
    .background(Colors.listGround)
  }

  #Preview("The camera denied, light and dark") {
    LightAndDark {
      HomeEmpty(empty: PreviewStates.homeEmptyCameraDenied, notes: true) { _ in }
        .padding()
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
        .background(Colors.listGround)
    }
  }
#endif
