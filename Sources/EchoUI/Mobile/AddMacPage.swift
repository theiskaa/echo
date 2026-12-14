import SwiftUI

/// The page for adding a Mac on iOS, and what shows while none is known: one column down the ground of a page of
/// lists, from its top. It opens centred with Echo's icon and its title, and, where the device can scan, what to do on
/// the Mac and Scan Code, blue and as wide as the column, or in the button's place why Echo can't use the camera, with
/// Open Settings where the person can change that, and that Local Network is off for Echo, with Open Settings, when a
/// look found it so. Then, until this device first pairs, one quiet line that says what the Mac will see it as, with
/// Change; the Macs found, each with Pair, a section for each place they were found that shows only with one; the field
/// for a Mac's Tailscale name, with Pair at its end once what is typed is a name or an address; and at the foot where
/// to get Echo for the Mac, with Share. The page is iOS's own because pairing starts on it: the Mac's empty page only
/// leads to Setup, and the Macs it finds are rows of its sidebar.
struct AddMacPage: View {
  let page: AddMacPageState
  /// Whether it stands in the sheet for adding a Mac, under the camera: there the sheet's bar has the title and the
  /// camera is Scan Code, so its top says only why the camera can't scan, where it can't.
  var inSheet = false
  /// How many times the person chose to type a Mac's name: each time the field for it takes the keyboard.
  var nameAsks = 0
  /// Whether it shows the field for a Mac's name alone, as the sheet for adding a Mac does once the person chose to
  /// type one.
  var nameOnly = false
  let send: (MobileEvent) -> Void
  private let look = FormLook.page
  @FocusState private var nameFocused: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.xl) {
      if nameOnly {
        byName
      } else {
        if inSheet {
          cameraNote
        } else {
          intro
        }
        localNetwork
        seenAsLine
        nearby
        byName
        getEcho
      }
    }
    .frame(maxWidth: SheetLayout.column)
    .padding(.top, Spacing.s)
    // The field alone stands right over the keyboard, the sheet's own margin under it.
    .padding(.bottom, nameOnly ? .zero : Spacing.xl)
    .animation(Motion.strong(Motion.crossFade), value: page.canPairTyped)
    // What the page finds and what keeps it from finding changes in place: the Macs found, Local Network turned off,
    // the camera's note giving way to Scan Code.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.groups)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.localNetwork)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.scan)
  }

  // Echo's icon and the title, centred, then what to do on the Mac and Scan Code, or why the camera can't scan.
  private var intro: some View {
    VStack(spacing: Spacing.m) {
      AppIconArt(side: ScanLayout.icon)
        .accessibilityHidden(true)
      Text(page.title)
        .font(Typography.introTitle)
        .accessibilityAddTraits(.isHeader)
      if let scan = page.scan {
        Text(scan.line)
          .font(Typography.body)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
        scanCode(scan)
          .padding(.top, Spacing.s)
      }
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
  }

  // In the sheet, where the camera can't scan: the other ways to add a Mac, and why, with Open Settings where the
  // person can turn it on.
  @ViewBuilder private var cameraNote: some View {
    if let scan = page.scan, scan.note != nil {
      VStack(spacing: Spacing.m) {
        Text(scan.line)
          .font(Typography.body)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
        scanCode(scan)
      }
      .frame(maxWidth: .infinity)
    }
  }

  // Scan Code, as wide as the column; or in its place why Echo can't use the camera, with Open Settings where the
  // person can turn it on.
  @ViewBuilder private func scanCode(_ scan: AddMacScanState) -> some View {
    if let note = scan.note {
      FormGroup(look: look) {
        NoteRow(text: note, action: scan.openSettings.map { FormAction(title: $0) { send(.openSystemSettings) } })
      }
      .multilineTextAlignment(.leading)
      // At its whole height: without it the page drew the group shorter than its sentence and button.
      .fixedSize(horizontal: false, vertical: true)
    } else {
      Button {
        send(.scan(.open))
      } label: {
        Label(scan.scan, systemImage: "qrcode.viewfinder")
      }
      .buttonStyle(.capsule(.primary, .page, fills: true))
    }
  }

  // The name Macs see this device as, with the button that changes it; where text is at an accessibility size the
  // button goes under the words where the two don't fit side by side, so neither is broken inside a word.
  @ViewBuilder private var seenAsLine: some View {
    if let seenAs = page.seenAs {
      Group {
        if ControlLayout.controlMayGoUnder(at: textSize) {
          BesideOrUnderLayout(gap: Spacing.s, spacing: Spacing.s) {
            seenAsWords(seenAs)
            change(seenAs)
          }
        } else {
          HStack(spacing: Spacing.s) {
            seenAsWords(seenAs)
              .frame(maxWidth: .infinity, alignment: .leading)
            change(seenAs)
          }
        }
      }
      .padding(.horizontal, Spacing.xs)
    }
  }

  private func seenAsWords(_ seenAs: SeenAsState) -> some View {
    Text(seenAs.text(quiet: .secondary, strong: .primary))
      .font(Typography.small)
      .fixedSize(horizontal: false, vertical: true)
  }

  private func change(_ seenAs: SeenAsState) -> some View {
    Button(seenAs.change) { send(.deviceName) }
      .buttonStyle(.capsule(.quiet, .small))
  }

  // That Local Network is off for Echo, with the button to its page in Settings.
  @ViewBuilder private var localNetwork: some View {
    if let localNetwork = page.localNetwork {
      FormGroup(look: look) {
        NoteRow(text: localNetwork, action: FormAction(title: page.openSettings) { send(.openSystemSettings) })
      }
    }
  }

  // The Macs found, to pair with, a row each, under where they were found.
  private var nearby: some View {
    ForEach(page.groups) { group in
      FormGroup(title: group.title, look: look) {
        ForEach(group.macs) { mac in
          FormRow(symbol: mac.symbol, title: mac.name) {
            Button(page.pair) { send(.main(.open(id: mac.id))) }
              .buttonStyle(.capsule(.quiet, .small))
              .disabled(!mac.canOpen)
          }
        }
      }
    }
  }

  // A Mac by its name or address, typed, with Pair once there is something to pair with.
  private var byName: some View {
    FormGroup(title: page.tailscale, look: look, rowsLead: .nothing) {
      FormRow {
        TextField(
          page.tailscale,
          text: Binding(get: { page.typed }, set: { send(.typed($0)) }),
          prompt: Text(page.typedPlaceholder)
        )
        .rowField()
        .focused($nameFocused)
        .submitLabel(.go)
        .onSubmit { send(.pairTyped) }
      } trailing: {
        if page.canPairTyped {
          Button(page.pair) { send(.pairTyped) }
            .buttonStyle(.capsule(.quiet, .small))
            .transition(.opacity)
        }
      }
    }
    .modifier(ClearOfKeyboard())
    .onChange(of: nameAsks, initial: true) { _, asks in
      if asks > 0 {
        nameFocused = true
      }
    }
  }

  // Where a Mac gets Echo, with the link to send it.
  private var getEcho: some View {
    HStack(spacing: Spacing.s) {
      Text(page.getEcho)
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
      if let link = page.link {
        ShareLink(page.share, item: link)
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
    .padding(.horizontal, Spacing.xs)
  }
}

#if DEBUG
  #Preview("Found, none, Local Network off, a name typed and only paired") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.addMacPages, id: \.name) { sample in
          PageScroll(alignment: .top) {
            AddMacPage(page: sample.state) { _ in }
          }
          .frame(width: SheetLayout.column, height: SheetLayout.column)
          .background(Palette.listGround)
          Divider()
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
  }

  #Preview("With Scan Code, and with the camera off, in a narrow room") {
    HStack(spacing: 0) {
      ForEach(PreviewStates.addMacScans, id: \.name) { sample in
        PageScroll(alignment: .top) {
          AddMacPage(page: sample.state) { _ in }
        }
        .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
        .background(Palette.listGround)
      }
    }
  }

  #Preview("Found, dark, in a narrow room") {
    PageScroll(alignment: .top) {
      AddMacPage(page: PreviewStates.addMacFound) { _ in }
    }
    .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
    .background(Palette.listGround)
    .preferredColorScheme(.dark)
  }
#endif
