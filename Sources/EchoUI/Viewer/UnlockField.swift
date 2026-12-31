import SwiftUI

/// Where the other Mac's password is typed at its lock screen, drawn as the Mac's own lock screen draws it: a capsule
/// with the round arrow that sends it inside, and under it a quiet line, on one line where it fits, that the password
/// is never kept. What is typed lives only in the field, or the page it is on; Return or the arrow sends it once and
/// empties the field at once, so nothing of it stays here. It takes the keys as it appears. While what was sent is
/// tried there, the empty field says so and the arrow spins; a try that leaves the Mac locked shakes the field, as a
/// password field does at a wrong password, edges it in red and says so under it. With Reduce Motion it doesn't shake.
struct UnlockField: View {
  let entry: UnlockEntry
  let send: (ViewerEvent) -> Void
  @State private var ownDraft = ""
  @Environment(\.unlockDraft) private var pageDraft
  // How many tries left the Mac locked while this showed, which the shake follows.
  @State private var misses = 0
  @FocusState private var focused: Bool
  // The field in the page that scrolls it, and the field with what a try told under it.
  @State private var fieldPlace = UUID()
  @State private var toldPlace = UUID()
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: ViewerLayout.unlockNoteGap) {
      VStack(spacing: ViewerLayout.unlockNoteGap) {
        field
          .frame(maxWidth: ViewerLayout.unlockWidth)
          .id(fieldPlace)
        if let note = entry.note {
          oneLineWhereItFits(noteLine(note))
            .transition(.opacity)
        }
      }
      .id(toldPlace)
      // With what a try told, once there is any, clear of the keyboard as the field is.
      .preference(key: FocusedRowField.self, value: focused ? (entry.note == nil ? fieldPlace : toldPlace) : nil)
      footnote
    }
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: entry)
    .onAppear { focused = true }
    .onChange(of: entry.isSending) {
      if !entry.isSending {
        focused = true
      }
    }
    .onChange(of: entry.note) { _, note in
      if let note {
        misses += 1
        AccessibilityNotification.Announcement(note)
          .post()
      }
    }
  }

  // The capsule, shaking each time a try leaves the Mac locked, its edge red until the next try. It keeps the keys
  // while what was sent is tried, so the keyboard stays and nothing on the page moves; Return sends nothing then.
  private var field: some View {
    HStack(spacing: Spacing.s) {
      SecureField(entry.placeholder, text: draft)
        .textFieldStyle(.plain)
        .autocorrectionDisabled()
        .font(Typography.body)
        #if os(iOS)
          .textInputAutocapitalization(.never)
          .submitLabel(.go)
        #endif
        .focused($focused)
        .onSubmit(unlock)
        .multilineTextAlignment(.leading)
      arrow
    }
    .padding(.leading, ViewerLayout.unlockLead)
    .padding(.trailing, ViewerLayout.unlockTrail)
    .controlHeight(ViewerLayout.unlockHeight)
    .background(Colors.unlockField, in: Capsule())
    .overlay {
      Capsule()
        .strokeBorder(edge, lineWidth: edgeWidth)
    }
    .contentShape(Capsule())
    .onTapGesture { focused = true }
    .keyframeAnimator(initialValue: CGFloat.zero, trigger: shakes) { content, swing in
      content
        .offset(x: swing)
    } keyframes: { _ in
      KeyframeTrack {
        LinearKeyframe(ViewerLayout.unlockShake, duration: Motion.unlockSwing)
        LinearKeyframe(-ViewerLayout.unlockShake * Motion.unlockSwingFade, duration: Motion.unlockSwing)
        LinearKeyframe(
          ViewerLayout.unlockShake * Motion.unlockSwingFade * Motion.unlockSwingFade,
          duration: Motion.unlockSwing
        )
        SpringKeyframe(.zero, duration: Motion.unlockSwing)
      }
    }
  }

  // The round arrow that sends what is typed: blue once there is something to send, and spinning, blue, while what
  // was sent is tried, so it reads as working rather than as off; it takes no touch then.
  private var arrow: some View {
    Button(action: unlock) {
      ZStack {
        Circle()
          .fill(isLit ? AnyShapeStyle(Colors.acting) : AnyShapeStyle(Colors.unlockArrowIdle))
        if entry.isSending {
          ProgressView()
            .controlSize(.small)
            .tint(Colors.onAccent)
            .environment(\.colorScheme, .dark)
        } else {
          Image(systemName: "arrow.right")
            .font(ViewerLayout.unlockArrowGlyph)
            .foregroundStyle(isLit ? AnyShapeStyle(Colors.onAccent) : AnyShapeStyle(.tertiary))
        }
      }
      .frame(width: ViewerLayout.unlockArrow, height: ViewerLayout.unlockArrow)
      .contentShape(ControlTouch.circle)
      .modifier(PointerLight(outline: .circle))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(entry.button)
    .disabled(typed.isEmpty && !entry.isSending)
    .allowsHitTesting(!entry.isSending)
    .accessibilityRespondsToUserInteraction(!entry.isSending)
  }

  private var footnote: some View {
    oneLineWhereItFits(
      Text("\(Image(systemName: "lock.fill")) \(entry.footnote)")
        .font(Typography.caption)
        .foregroundStyle(Colors.secondaryLabel)
    )
  }

  private func noteLine(_ note: String) -> some View {
    Text("\(Image(systemName: "exclamationmark.circle.fill")) \(note)")
      .font(Typography.small)
      .foregroundStyle(Colors.destructiveInk)
  }

  // On one line where the message leaves it room, wider than the field as the lock screen's own lines under its field
  // are; else it wraps.
  private func oneLineWhereItFits(_ line: some View) -> some View {
    ViewThatFits(in: .horizontal) {
      line
        .lineLimit(1)
        .fixedSize()
      if ControlLayout.growsWithText {
        EvenRows {
          line
            .fixedSize(horizontal: false, vertical: true)
        }
      } else {
        line
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private var draft: Binding<String> {
    pageDraft ?? $ownDraft
  }

  private var typed: String {
    draft.wrappedValue
  }

  private var isLit: Bool {
    !typed.isEmpty || entry.isSending
  }

  private var edge: Color {
    entry.note == nil ? Colors.unlockFieldEdge : Colors.destructive
  }

  private var edgeWidth: CGFloat {
    entry.note == nil ? ControlLayout.hairline : ViewerLayout.unlockMissEdge
  }

  private var shakes: Int {
    reduceMotion ? .zero : misses
  }

  // Sends what was typed once, emptying the field as it goes; while one is on its way, Return keeps what is typed.
  private func unlock() {
    guard !typed.isEmpty, !entry.isSending else {
      return
    }
    let password = HiddenText(typed)
    draft.wrappedValue = ""
    send(.unlock(password))
  }
}

#if DEBUG
  #Preview("Ready, unlocking and still locked, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        UnlockField(entry: PreviewStates.unlockReady) { _ in }
        UnlockField(entry: PreviewStates.unlockSending) { _ in }
        UnlockField(entry: PreviewStates.unlockStill) { _ in }
      }
      .sampleOver(Colors.page)
    }
  }
#endif
