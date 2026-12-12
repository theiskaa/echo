import SwiftUI

/// What a page opens with while it has no Mac to show: Echo's mark in grey, or the app's icon, a title, a sentence, and
/// the buttons that lead on, side by side under them.
struct PageIntro<Actions: View>: View {
  let title: String
  let detail: String
  /// The side of the app's icon drawn over the title; nil for Echo's mark in grey.
  var icon: CGFloat?
  /// The buttons under the sentence, each drawn as a large capsule of the kind a second button takes.
  @ViewBuilder let actions: Actions

  var body: some View {
    VStack(spacing: MainLayout.pageGap) {
      head
        .accessibilityHidden(true)
      Text(title)
        .font(Typography.introTitle)
        .accessibilityAddTraits(.isHeader)
      Text(detail)
        .font(Typography.body)
        .lineSpacing(Typography.bodyLeading)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      HStack(spacing: ViewerLayout.actionGap) {
        actions
      }
      .buttonStyle(.capsule(.secondary, .large))
      .padding(.top, MainLayout.openGap)
    }
    .multilineTextAlignment(.center)
  }

  @ViewBuilder private var head: some View {
    if let icon {
      AppIconArt(side: icon)
    } else {
      EchoMark(active: false)
        .foregroundStyle(Palette.device)
        .frame(width: MainLayout.pageMark, height: MainLayout.pageMark)
    }
  }
}

#if DEBUG
  #Preview("The Mac's two buttons, and Share alone, dark") {
    let empty = PreviewStates.noMacsPage
    let add = PreviewStates.addMacFound
    VStack(spacing: 0) {
      PageIntro(title: empty.title, detail: empty.detail) {
        Button(empty.openSetup) {}
        if let lookAgain = empty.lookAgain {
          Button(lookAgain) {}
        }
      }
      .padding(Spacing.xl)
      .frame(width: 460)
      .background(Palette.page)
      PageIntro(title: add.title, detail: add.getEcho) {
        Button(add.share) {}
      }
      .padding(Spacing.xl)
      .frame(width: 460)
      .background(Palette.page)
      .environment(\.colorScheme, .dark)
    }
  }
#endif
