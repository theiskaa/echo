import SwiftUI

/// The sidebar's content, straight on the window's ground under the window buttons: This Mac, the other Macs and
/// "Pair…", scrolling when they don't fit, to the row chosen where the arrows leave its sight, and the gear at its
/// foot. Always laid out at its whole width, so hiding it cuts it off rather than laying it out again.
struct Sidebar: View {
  let state: SidebarState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      ScrollViewReader { scroll in
        ScrollView {
          rows
            .padding(.horizontal, MainLayout.sidebarInset)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onChange(of: state.selected) { _, chosen in
          if let chosen {
            scroll.scrollTo(chosen)
          }
        }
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

  private var rows: some View {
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
        .padding(.top, MainLayout.sectionGap - MainLayout.headingInset.top)
      if state.isLooking {
        LookingRow(title: state.lookingTitle)
      }
      ForEach(state.macs) { mac in
        SidebarMacRow(
          mac: mac,
          isSelected: state.selected == .mac(mac.id),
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
      PairRow(title: state.pair, isSelected: state.selected == .add) {
        sendMain(.select(.add))
      }
      .id(SidebarItem.add)
    }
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
