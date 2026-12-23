import SwiftUI

/// The sidebar's content, straight on the window's ground under the window buttons: This Mac; the person's other Macs
/// under a title with the plus that pairs a device; the Macs nearby that aren't paired, each with Pair; and at its foot
/// Finish setting up, where the introduction was skipped, and the gear. What is over the list stays where it is as the
/// list scrolls, also to the row chosen where the arrows leave its sight; in a window too low for that all of it
/// scrolls. Always laid out at its whole width, so hiding it cuts it off rather than laying it out again.
struct Sidebar: View {
  let state: SidebarState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      ScrollViewReader { scroll in
        ViewThatFits(in: .vertical) {
          // The list's own top is part of the gap between its title and its first row.
          VStack(spacing: MainLayout.rowGap - MainLayout.listTop) {
            head
            scrolling(top: MainLayout.listTop) { list }
              .frame(minHeight: MainLayout.listLeast, idealHeight: MainLayout.listLeast)
          }
          scrolling(top: 0) {
            VStack(spacing: MainLayout.rowGap) {
              head
              list
            }
          }
        }
        .onChange(of: state.selected) { _, chosen in
          if let chosen {
            scroll.scrollTo(chosen)
          }
        }
      }
      if let finishing = state.finishing {
        FinishingRow(line: finishing) { sendMain(.introduction(.resume)) }
          .padding(.horizontal, MainLayout.finishingSide)
          .padding(.bottom, MainLayout.rowGap)
      }
      Button {
        send(.panel(.settings))
      } label: {
        Image(systemName: "gearshape")
      }
      .buttonStyle(GlyphButtonStyle())
      .help(state.settings)
      .accessibilityLabel(state.settings)
      .padding(MainLayout.footInset)
    }
    .padding(.top, state.topBand)
    .frame(width: MainLayout.sidebarWidth)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  private var head: some View {
    VStack(alignment: .leading, spacing: MainLayout.rowGap) {
      heading(state.thisMac.heading)
      ThisMacRow(
        thisMac: state.thisMac,
        editor: state.editor,
        rename: state.rename,
        editLook: state.editLook,
        send: send
      )
      heading(state.macsHeading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .trailing) { plus }
        .padding(.top, MainLayout.sectionGap - MainLayout.headingInset.top)
    }
    .padding(.horizontal, MainLayout.sidebarInset)
  }

  private var plus: some View {
    Button {
      sendMain(.select(.add))
    } label: {
      Image(systemName: "plus")
    }
    .buttonStyle(.circle(state.selected == .add ? .plain : .quiet, .small))
    .disabled(!state.canPair)
    .help(state.pair)
    .accessibilityLabel(state.pair)
    .accessibilityAddTraits(state.selected == .add ? .isSelected : [])
    // In the middle of the title's line, whose insets differ.
    .padding(.bottom, MainLayout.headingInset.bottom - MainLayout.headingInset.top)
  }

  private var list: some View {
    VStack(alignment: .leading, spacing: MainLayout.rowGap) {
      if state.isLooking {
        LookingRow(title: state.lookingTitle)
      }
      if let none = state.noneYet {
        Text(none)
          .font(Typography.small)
          .foregroundStyle(.secondary)
          .padding(.horizontal, MainLayout.rowInset)
          .padding(.top, MainLayout.headingInset.top)
      }
      ForEach(state.macs) { row($0) }
      if !state.nearby.isEmpty {
        heading(state.nearbyHeading)
          .padding(.top, MainLayout.sectionGap - MainLayout.headingInset.top)
        ForEach(state.nearby) { row($0, pair: state.pairMac) }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, MainLayout.sidebarInset)
  }

  private func row(_ mac: PanelMac, pair: String? = nil) -> some View {
    SidebarMacRow(
      mac: mac,
      isSelected: state.selected == .mac(mac.id),
      pair: pair,
      editor: state.editor,
      rename: state.rename,
      editLook: state.editLook,
      opensOnReturn: state.returnOpens == mac.id,
      forget: state.forgets[mac.id],
      press: { send(.press(row: mac.id)) },
      send: sendMain
    )
    .id(SidebarItem.mac(mac.id))
  }

  // Scrolls where its content doesn't fit, a row fading out at each edge rather than being cut there, and the row
  // scrolled to standing clear of the foot, and of the top by as much as is given.
  private func scrolling(top: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
    ScrollView {
      content()
    }
    .scrollBounceBehavior(.basedOnSize)
    .contentMargins(.top, top, for: .scrollContent)
    .contentMargins(.bottom, MainLayout.listFoot, for: .scrollContent)
    .fadingEdges(top: MainLayout.listTop, foot: MainLayout.listFoot)
  }

  private func sendMain(_ event: MainEvent) {
    send(.main(event))
  }

  private func heading(_ title: String) -> some View {
    Text(title)
      .font(Typography.section)
      .foregroundStyle(.secondary)
      .padding(MainLayout.headingInset)
      .accessibilityAddTraits(.isHeader)
  }
}

#if DEBUG
  @MainActor private func sidebars() -> some View {
    ScrollView(.horizontal) {
      HStack(alignment: .top, spacing: 0) {
        ForEach(PreviewStates.sidebars, id: \.name) { sample in
          Sidebar(state: sample.state) { _ in }
            .frame(height: PreviewStates.mainSize.height)
            .background(Colors.groundRecessed)
        }
      }
    }
  }

  #Preview("Every state") {
    sidebars()
  }

  #Preview("Every state, dark") {
    sidebars()
      .preferredColorScheme(.dark)
  }
#endif
