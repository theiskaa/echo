import SwiftUI

/// The home on iOS while this device knows no Mac: the title and what pairing gives, then what to do on the Mac in
/// three numbered steps, over them that Local Network is off for Echo, while it is, and at the foot, or under the steps
/// where these stand beside the words or on the page, why the camera can't scan, each with Open Settings where the
/// person can change that. The bar over it has Echo's mark, so it shows none of its own. Under the steps it says while
/// a look is under way, in a place kept while no Mac is found, so a look starting or ending moves nothing; with Local
/// Network off there is no such place, as Echo can't look, nor over a note at the foot, which needs the room on a small
/// phone. It takes the whole height it is given, its words standing above the middle, over
/// ``HomeFirstActions`` at the window's foot; in a low, wide room, as on a phone held sideways, its words stand beside
/// the steps instead, those buttons under them, so all is in sight at once. The Macs found nearby lead the steps, which
/// then follow under their own heading. With room for the list and the page it is the page, the Macs found leading its
/// steps and its buttons under them, or over them in a low page (``HomeWelcome``).
struct HomeEmpty<Found: View>: View {
  let empty: HomeEmptyState
  /// The buttons under its words, which then stand beside its steps rather than over them; nil where the window's foot
  /// has them, or its page.
  var beside: HomeFirstActions?
  /// The buttons on the page beside the list, under its steps and with Echo's icon over its words but where ``isLow``;
  /// nil elsewhere.
  var page: HomeFirstActions?
  /// Whether that page is as low as a phone held sideways, where the buttons stand over the steps and Echo's icon is
  /// left out, so what to do is in sight without a scroll.
  var isLow = false
  /// That a look is under way, said under the steps; nil while none is.
  var looking: String?
  /// Whether the place under the steps that says a look is under way is kept: while no Mac is found nearby, so the
  /// look starting and ending moves nothing.
  var holdsLooking = false
  let send: (MobileEvent) -> Void
  /// The Macs found nearby under their heading, drawn over the steps.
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
          localNetwork
          steps
          cameraNote
          lookingSlot
        }
        .accessibilitySortPriority(1)
      }
      .accessibilityElement(children: .contain)
    } else if let page {
      VStack(spacing: Spacing.xl) {
        if !isLow {
          AppIconArt(side: HomeLayout.welcomeIcon)
            .accessibilityHidden(true)
        }
        intro(.center, words: .center)
        if isLow {
          page
        }
        found
        localNetwork
        steps
        if !isLow {
          page
        }
        cameraNote
        lookingSlot
      }
    } else {
      VStack(spacing: .zero) {
        Spacer(minLength: .zero)
        VStack(spacing: Spacing.xl) {
          intro(.center, words: .center)
            .padding(.horizontal, HomeLayout.introInset)
          found
          localNetwork
          steps
          if empty.note == nil {
            lookingSlot
          }
        }
        // Twice the room over the words, so they stand above the middle.
        Spacer(minLength: .zero)
        Spacer(minLength: .zero)
        cameraNote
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
      EvenWords(empty.detail)
        .font(Typography.body)
        .foregroundStyle(Colors.secondaryLabel)
    }
    .multilineTextAlignment(words)
    .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
  }

  // What to do on the Mac, under their own heading, where they follow the Macs found nearby.
  private var steps: some View {
    HomeSection(heading: empty.stepsHeading) {
      MacSteps(steps: empty.steps, link: empty.link, share: empty.share)
    }
  }

  // That a look is under way, in the place kept for it under the steps; none while Local Network is off, as no look is.
  @ViewBuilder private var lookingSlot: some View {
    if holdsLooking, empty.localNetwork == nil {
      StateSlot(value: looking) { looking in
        if let looking {
          LookingRow(title: looking)
        }
      }
      .frame(maxWidth: .infinity, minHeight: ControlLayout.macRow)
    }
  }

  // That Local Network is off for Echo, with Open Settings, over the steps: until it is on, no step finds a Mac.
  @ViewBuilder private var localNetwork: some View {
    if let localNetwork = empty.localNetwork {
      LocalNetworkNote(note: localNetwork, send: send)
        .transition(.opacity)
    }
  }

  // Why the camera can't scan, with Open Settings where the person can change that, a group of its own.
  @ViewBuilder private var cameraNote: some View {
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
