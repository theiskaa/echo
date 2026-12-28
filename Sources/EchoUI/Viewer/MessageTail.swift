import SwiftUI

/// What stands under a viewer message's words: the code to compare, then where a locked Mac's password is typed, what
/// is done already beside a tick, a wait's words beside a spinner or the buttons that lead on, then the help line, each
/// only where the message has it.
struct MessageTail: View {
  let message: ViewerMessage
  /// Whether the buttons are drawn here, or at the page's foot, by whoever placed the words.
  var actions = true
  /// Whether the code is large and as wide as its room, its answers sharing that width under it.
  var asks = false
  let send: (ViewerEvent) -> Void

  var body: some View {
    VStack(spacing: 0) {
      if let code = message.code {
        MessageCode(code: code, fills: asks, large: asks)
          .padding(.top, ViewerLayout.codeGap)
      }
      if let unlock = message.unlock {
        UnlockField(entry: unlock, send: send)
          .padding(.top, ViewerLayout.unlockTop)
      }
      quietOrActions
      if let help = message.help {
        helpLine(help, path: message.helpPath)
          .fixedSize(horizontal: false, vertical: ControlLayout.growsWithText)
          .frame(maxWidth: ViewerLayout.helpWidth)
          .padding(.top, ViewerLayout.helpGap)
      }
    }
  }

  // Under the words: a quiet line, or the message's buttons.
  @ViewBuilder private var quietOrActions: some View {
    if let done = message.done {
      quiet(done) {
        Image(systemName: "checkmark")
          .fontWeight(.semibold)
          .accessibilityHidden(true)
      }
      .padding(.top, ViewerLayout.doneGap)
    } else if let waiting = message.waiting {
      quiet(waiting) {
        ProgressView()
          .controlSize(.small)
      }
      .padding(.top, ViewerLayout.waitingGap)
    } else if actions, message.secondary != nil || message.action != nil {
      MessageActions(message: message, shares: asks, send: send)
        .padding(.top, asks ? Spacing.m : ViewerLayout.actionsGap)
    }
  }

  // Words after their mark on one line where they fit, and otherwise, where text grows, under it, on as many lines as
  // they take, so a word never breaks and none is cut.
  private func quiet(_ words: String, @ViewBuilder mark: () -> some View) -> some View {
    let line = HStack(spacing: Spacing.s) {
      mark()
      Text(words)
    }
    return Group {
      if ControlLayout.growsWithText {
        ViewThatFits(in: .horizontal) {
          line
          VStack(spacing: Spacing.s) {
            mark()
            Text(words)
          }
          .fixedSize(horizontal: false, vertical: true)
        }
      } else {
        line
      }
    }
    .font(Typography.small)
    .foregroundStyle(Colors.secondaryLabel)
    .accessibilityElement(children: .combine)
  }

  // A path stands beside its lead where both fit on one line, else on a line of its own, and one too long
  // for that is broken, on iOS on lines of like length under its lead.
  @ViewBuilder private func helpLine(_ lead: String, path: String?) -> some View {
    // Secondary, not tertiary: tertiary is under 2.3:1 on the stage in either appearance.
    if let path {
      let lead = Text(lead)
        .font(Typography.help)
        .foregroundStyle(Colors.secondaryLabel)
      let strong = Text(path)
        .font(Typography.helpStrong)
        .foregroundStyle(ViewerLayout.helpPath)
      ViewThatFits(in: .horizontal) {
        Text("\(lead) \(strong)")
        VStack(spacing: 0) {
          lead
          strong
        }
        if ControlLayout.growsWithText {
          VStack(spacing: 0) {
            lead
            EvenWords(path)
              .font(Typography.helpStrong)
              .foregroundStyle(ViewerLayout.helpPath)
          }
        } else {
          Text("\(lead) \(strong)")
        }
      }
      .accessibilityElement(children: .combine)
    } else {
      EvenWords(lead)
        .font(Typography.help)
        .foregroundStyle(Colors.secondaryLabel)
    }
  }
}

#if DEBUG
  #Preview("Ended, comparing the code and waiting, light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.xl) {
        ForEach([PreviewStates.ended, PreviewStates.compare, PreviewStates.matched], id: \.title) { message in
          MessageTail(message: message) { _ in }
            .frame(width: ViewerLayout.messageWidth)
        }
      }
      .sampleOver(Colors.card)
    }
  }
#endif
