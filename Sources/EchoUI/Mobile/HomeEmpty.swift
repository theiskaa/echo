import SwiftUI

/// The home on iOS while this device knows no Mac: the app's icon, the title and what pairing gives, then what to do on
/// the Mac in two numbered steps, and at the foot, at the thumb, the one thing to do here, with the page for adding a
/// Mac under it where that isn't the one thing, and over it why the camera can't scan, with Open Settings where the
/// person can change that. Where that page already shows beside the home it holds the buttons and says why, so they
/// don't show here. It takes the whole height it is given, its words standing above the middle.
struct HomeEmpty: View {
  let empty: HomeEmptyState
  /// Whether its buttons show: not where the page for adding a Mac shows beside the home.
  let actions: Bool
  let send: (MobileEvent) -> Void

  var body: some View {
    VStack(spacing: Spacing.xl) {
      Spacer(minLength: .zero)
      intro
      steps
      Spacer(minLength: .zero)
      if actions {
        buttons
      }
    }
  }

  // The app's icon, the title and the line under it, centred.
  private var intro: some View {
    VStack(spacing: Spacing.s) {
      AppIconArt(side: HomeLayout.emptyIcon)
        .padding(.bottom, Spacing.s)
        .accessibilityHidden(true)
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

  // Why the camera can't scan, the one thing to do, as wide as the column, and the page for adding a Mac under it.
  private var buttons: some View {
    VStack(spacing: Spacing.s) {
      if let note = empty.note {
        FormGroup(look: .page) {
          NoteRow(text: note, action: empty.openSettings.map { FormAction(title: $0) { send(.openSystemSettings) } })
        }
        .padding(.bottom, Spacing.s)
      }
      Button {
        send(empty.action.event)
      } label: {
        Label(empty.action.title, systemImage: empty.action.symbol)
      }
      .buttonStyle(.capsule(.primary, .page, fills: true))
      if let other = empty.other {
        Button {
          send(other.event)
        } label: {
          Text(other.title)
            .frame(minHeight: ControlLayout.pageButton)
            .contentShape(Rectangle())
        }
        .font(Typography.body)
        .buttonStyle(.borderless)
      }
    }
  }
}

#if DEBUG
  #Preview("With its buttons and without, light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.xxxl) {
        HomeEmpty(empty: PreviewStates.homeEmpty, actions: true) { _ in }
        HomeEmpty(empty: PreviewStates.homeEmpty, actions: false) { _ in }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.iPadSize.height)
      .background(Palette.listGround)
    }
  }

  #Preview("The camera denied, light and dark") {
    LightAndDark {
      HomeEmpty(empty: PreviewStates.homeEmptyCameraDenied, actions: true) { _ in }
        .padding()
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
        .background(Palette.listGround)
    }
  }
#endif
