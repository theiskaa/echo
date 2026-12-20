import SwiftUI

/// What stands under a viewer message's words: the code to compare, then where a locked Mac's password is typed, a
/// wait's spinner and words or the buttons that lead on, then the help line, each only where the message has it.
struct MessageTail: View {
  let message: ViewerMessage
  let send: (ViewerEvent) -> Void

  var body: some View {
    VStack(spacing: 0) {
      if let code = message.code {
        codeBox(code)
      }
      if let unlock = message.unlock {
        UnlockField(entry: unlock, send: send)
          .padding(.top, ViewerLayout.unlockTop)
      }
      waitOrActions
      if let help = message.help {
        helpLine(help, path: message.helpPath)
          .fixedSize(horizontal: false, vertical: ControlLayout.growsWithText)
          .frame(maxWidth: ViewerLayout.helpWidth)
          .padding(.top, ViewerLayout.helpGap)
      }
    }
  }

  // Under the words: a wait's spinner and words, or the message's buttons.
  @ViewBuilder private var waitOrActions: some View {
    if let waiting = message.waiting {
      fitted {
        HStack(spacing: Spacing.s) {
          wait(waiting)
        }
      } column: {
        VStack(spacing: Spacing.s) {
          wait(waiting)
        }
        .fixedSize(horizontal: false, vertical: true)
      }
      .font(Typography.small)
      .foregroundStyle(.secondary)
      .accessibilityElement(children: .combine)
      .padding(.top, ViewerLayout.waitingGap)
    } else if message.secondary != nil || message.action != nil {
      fitted {
        HStack(spacing: ViewerLayout.actionGap) {
          if let secondary = message.secondary {
            button(secondary)
          }
          if let action = message.action {
            button(action)
          }
        }
      } column: {
        VStack(spacing: ViewerLayout.actionGap) {
          if let action = message.action {
            button(action, fills: true)
          }
          if let secondary = message.secondary {
            button(secondary, fills: true)
          }
        }
      }
      .padding(.top, ViewerLayout.actionsGap)
    }
  }

  private func codeBox(_ code: String) -> some View {
    VStack(spacing: Spacing.xxs) {
      if let label = message.codeLabel {
        Text(label)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
      }
      Text(code)
        .font(Typography.viewerCode)
        .tracking(Typography.viewerCodeSize * Typography.codeSpacing)
        .lineLimit(ViewerLayout.codeShrinks ? 1 : nil)
        .minimumScaleFactor(ViewerLayout.codeShrinks ? Typography.oneLineLeastScale : 1)
        .padding(.leading, Typography.viewerCodeSize * Typography.codeSpacing)
        .textSelection(.enabled)
    }
    .padding(ViewerLayout.codeBoxPadding)
    .background(Colors.codeBox, in: RoundedRectangle(cornerRadius: Radius.group))
    .accessibilityElement(children: .combine)
    .padding(.top, ViewerLayout.codeGap)
  }

  // A line as it stands where it fits on one, and otherwise, where text grows, its parts one over the other: the
  // buttons as wide as the message, the default first, and a wait's words under its spinner, on as many lines as they
  // take, so a word never breaks and none is cut.
  @ViewBuilder private func fitted(
    @ViewBuilder _ line: () -> some View,
    @ViewBuilder column: () -> some View
  ) -> some View {
    if ControlLayout.growsWithText {
      ViewThatFits(in: .horizontal) {
        line()
        column()
      }
    } else {
      line()
    }
  }

  @ViewBuilder private func wait(_ words: String) -> some View {
    ProgressView()
      .controlSize(.small)
    Text(words)
  }

  private func button(_ action: ViewerAction, fills: Bool = false) -> some View {
    // The whole capsule takes the click and darkens while pressed.
    Button(action.title) { send(action.event) }
      .buttonStyle(.capsule(action.isDefault ? .primary : .secondary, .large, fills: fills))
      .keyboardShortcut(action.isDefault ? .defaultAction : nil)
  }

  private func helpLine(_ lead: String, path: String?) -> Text {
    // Secondary, not tertiary: tertiary is under 2.3:1 on the stage in either appearance.
    let lead = Text(lead)
      .font(Typography.help)
      .foregroundStyle(.secondary)
    guard let path else {
      return lead
    }
    let strong = Text(path)
      .font(Typography.helpStrong)
      .foregroundStyle(.secondary)
    return Text("\(lead) \(strong)")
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
      .padding(Spacing.l)
      .background(Colors.card)
    }
  }
#endif
