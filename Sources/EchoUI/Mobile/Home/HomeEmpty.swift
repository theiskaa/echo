import SwiftUI

/// The home on iOS while this device knows no Mac: the title and what pairing gives, then what to do on the Mac in
/// three numbered steps, and at the foot that Local Network is off for Echo, while it is, and why the camera can't
/// scan, each with Open Settings where the person can change that. The bar over it has Echo's mark, so it shows none of
/// its own. Under the steps it says while a look is under way, in a place kept while no Mac is found, so a look
/// starting or ending moves nothing. It takes the whole height it is given, its words standing above the middle, over
/// ``HomeFirstActions`` at the window's foot; in a low, wide room, as on a phone held sideways, its words stand beside
/// the steps instead, those buttons under them, so all is in sight at once. There the Macs found nearby lead the steps,
/// which follow under their own heading; elsewhere the home draws those Macs after it. With room for the list and the
/// page it is the page, the Macs found leading its steps and its buttons under them (``HomeWelcome``).
struct HomeEmpty<Found: View>: View {
  let empty: HomeEmptyState
  /// The buttons under its words, which then stand beside its steps rather than over them; nil where the window's foot
  /// has them, or its page.
  var beside: HomeFirstActions?
  /// The buttons under its steps on the page beside the list, where Echo's icon stands over its words; nil elsewhere.
  var page: HomeFirstActions?
  /// That a look is under way, said under the steps; nil while none is.
  var looking: String?
  /// Whether the place under the steps that says a look is under way is kept: while no Mac is found nearby, so the
  /// look starting and ending moves nothing.
  var holdsLooking = false
  let send: (MobileEvent) -> Void
  /// The Macs found nearby under their heading, drawn over the steps where the words stand beside them, and on the page
  /// beside the list.
  @ViewBuilder let found: Found

  var body: some View {
    if let beside {
      HStack(alignment: .top, spacing: Spacing.xxxl) {
        VStack(spacing: Spacing.l) {
          intro(.leading, words: .leading)
            // VoiceOver reads the words, the Macs found and the steps, then the buttons, as it does with the words
            // over the steps and the buttons at the foot.
            .accessibilitySortPriority(2)
          beside
        }
        .frame(width: HomeLayout.emptyBeside)
        // In as far as Echo's lockup stands in the bar over them.
        .padding(.leading, HomeLayout.cardInset)
        VStack(alignment: .leading, spacing: HomeLayout.sectionGap) {
          found
          steps
          notes
          lookingSlot
        }
        .accessibilitySortPriority(1)
      }
      .accessibilityElement(children: .contain)
    } else if let page {
      VStack(spacing: Spacing.xl) {
        AppIconArt(side: HomeLayout.welcomeIcon)
          .accessibilityHidden(true)
        intro(.center, words: .center)
        found
        steps
        page
        notes
        lookingSlot
      }
    } else {
      VStack(spacing: .zero) {
        Spacer(minLength: .zero)
        VStack(spacing: Spacing.xl) {
          intro(.center, words: .center)
          MacSteps(steps: empty.steps, link: empty.link, share: empty.share)
          lookingSlot
        }
        // Twice the room over the words, so they stand above the middle.
        Spacer(minLength: .zero)
        Spacer(minLength: .zero)
        notes
          .padding(.top, Spacing.xl)
      }
    }
  }

  // The title and the line under it: centred over the steps, and from the leading side beside them.
  private func intro(_ alignment: HorizontalAlignment, words: TextAlignment) -> some View {
    VStack(alignment: alignment, spacing: Spacing.s) {
      Text(empty.title)
        .font(Typography.introTitle)
        .accessibilityAddTraits(.isHeader)
      Text(empty.detail)
        .font(Typography.body)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .multilineTextAlignment(words)
    .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
  }

  // What to do on the Mac, under their own heading, in as far as the steps' rows, where they follow the Macs found
  // nearby.
  private var steps: some View {
    HomeSection(heading: empty.stepsHeading, inset: FormLook.page.titleInset) {
      MacSteps(steps: empty.steps, link: empty.link, share: empty.share)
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

  // That Local Network is off for Echo, and why the camera can't scan, each with Open Settings where the person can
  // change that, a group of its own.
  @ViewBuilder private var notes: some View {
    if let localNetwork = empty.localNetwork {
      LocalNetworkNote(note: localNetwork, send: send)
        .transition(.opacity)
    }
    if let note = empty.note {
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
      HomeEmpty(empty: PreviewStates.homeEmpty) { _ in
      } found: {
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
      .background(Colors.listGround)
    }
  }

  #Preview("Held sideways, its words beside its steps and buttons") {
    HomeEmpty(
      empty: PreviewStates.homeEmpty,
      beside: HomeFirstActions(add: PreviewStates.homeScanCode, other: PreviewStates.homeEmpty.other) { _ in }
    ) { _ in
    } found: {
    }
    .padding()
    .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth)
    .background(Colors.listGround)
  }

  #Preview("Held sideways with a Mac found nearby, which leads the steps") {
    let home = PreviewStates.mobileHomeFound(paired: false).home
    HomeEmpty(
      empty: PreviewStates.homeEmptyFound,
      beside: home.add.map { HomeFirstActions(add: $0, other: PreviewStates.homeEmpty.other) { _ in } }
    ) { _ in
    } found: {
      HomeSection(heading: home.nearbyHeading) {
        ForEach(home.nearby) { mac in
          HomeMacRow(mac: mac, isChosen: false, corner: Radius.group) {
          } info: {
          }
          .background(Colors.listCard, in: RoundedRectangle(cornerRadius: Radius.group))
        }
      }
    }
    .padding()
    .frame(width: PreviewStates.phoneWidth * 2, height: PreviewStates.phoneWidth)
    .background(Colors.listGround)
  }

  #Preview("The camera denied and Local Network off, light and dark") {
    LightAndDark {
      HomeEmpty(empty: PreviewStates.homeEmptyBothOff) { _ in
      } found: {
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
      .background(Colors.listGround)
    }
  }
#endif
