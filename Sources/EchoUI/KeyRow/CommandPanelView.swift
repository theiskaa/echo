import SwiftUI

/// The panel of the Mac's commands over the pad while ⌘ is held, as iPadOS shows a keyboard's shortcuts while ⌘ is
/// held: its title and Close, then each command on a tile, its symbol over its name over its keys, in balanced lines of
/// equal cells on glass of its own (``CommandPanelLayout``), across a phone's row and no wider than its cells on
/// a wide one. The command under the finger that opened it is lit in the accent, and a tap on any chooses it. Each tile
/// tells where it stands in the row's room, so the command under the finger can be found. VoiceOver reads each as a
/// button, its keys after its name, and its escape closes the panel. Where its lines don't all fit in the room above
/// the row, as with every command on at a large text size, they scroll under the title, and only the
/// part of a tile in sight is told, so a finger sliding past the panel's top never chooses a command scrolled out of
/// it.
struct CommandPanelView: View {
  let state: CommandPanelState
  /// The row's width, which the panel's lines are laid out at.
  let width: CGFloat
  /// A key's height, as scaled.
  let key: CGFloat
  /// The most the panel may stand tall: the room above the row.
  let room: CGFloat
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var glyphSize = KeyRowLayout.glyphSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var glyphBox = KeyRowLayout.glyphBox
  // The title's height, as it last laid out.
  @State private var titleHeight: CGFloat = 0
  // Where each tile stands in the row's room, as they last laid out.
  @State private var laidOut: [MacCommand: CGRect] = [:]
  // Where the scrolling part shows in the row's room, once known; nil while nothing scrolls.
  @State private var inSight: CGRect?

  var body: some View {
    let layout = CommandPanelLayout(state.items, width: width, key: key, room: room, title: titleHeight)
    let reach = layout.told(laidOut, inSight: inSight)
    Group {
      if case .all(let height) = layout.scrolling {
        scrolling(height: height) {
          VStack(alignment: .leading, spacing: .zero) {
            title(layout)
            tiles(layout)
          }
        }
      } else {
        VStack(alignment: .leading, spacing: .zero) {
          title(layout)
          if case .lines(let height) = layout.scrolling {
            scrolling(height: height) {
              tiles(layout)
            }
          } else {
            tiles(layout)
          }
        }
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCardApart(radius: KeyRowLayout.panelCorner)
    .onPreferenceChange(CommandPanelFrames.self) { frames in
      laidOut = frames
    }
    .onChange(of: reach, initial: true) { _, reach in
      send(.commandsLaidOut(reach))
    }
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { send(.closeCommands) }
  }

  // The title, measured, as wide as the longest line.
  private func title(_ layout: CommandPanelLayout) -> some View {
    title
      .frame(width: layout.width)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { height in
        titleHeight = height
      }
  }

  // What scrolls, `height` tall, where it shows told in the row's room.
  private func scrolling(height: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
    ScrollView(.vertical, content: content)
      .scrollIndicators(.visible)
      .frame(height: height)
      .onGeometryChange(for: CGRect.self) { proxy in
        proxy.frame(in: KeyRowLayout.rowSpace)
      } action: { frame in
        inSight = frame
      }
      .onDisappear {
        inSight = nil
      }
  }

  // The commands, line by line, on cells of one width.
  private func tiles(_ layout: CommandPanelLayout) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(layout.lines.indices, id: \.self) { index in
        HStack(spacing: .zero) {
          ForEach(layout.lines[index]) { item in
            tile(item)
              .frame(width: layout.cell, height: layout.line)
          }
        }
      }
    }
  }

  // The title, and Close at the trailing end.
  private var title: some View {
    HStack(spacing: Spacing.s) {
      Text(state.title)
        .font(Typography.rowCommandsTitle)
        .foregroundStyle(.secondary)
        .accessibilityAddTraits(.isHeader)
      Spacer(minLength: .zero)
      Button {
        send(.closeCommands)
      } label: {
        Label(state.close, systemImage: KeyRowSymbols.closeCommands)
          .labelStyle(.iconOnly)
          .font(Typography.rowCommandsTitle)
          .frame(width: KeyRowFit.cell(key), height: KeyRowFit.cell(key))
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .foregroundStyle(.secondary)
    }
    .padding(KeyRowLayout.panelTitlePadding)
  }

  // A command: its symbol, name and keys on a tile, which tells where it stands.
  private func tile(_ item: CommandPanelState.Item) -> some View {
    Button {
      send(.command(item.command))
    } label: {
      VStack(spacing: .zero) {
        Image(systemName: item.symbol)
          .font(Typography.rowKey(glyphSize))
          .frame(height: glyphBox)
        Text(item.name)
          .font(Typography.rowCommandName)
          .lineLimit(1)
          .minimumScaleFactor(KeyRowLayout.wordLeastScale)
        Text(item.keys)
          .font(Typography.rowCommandKeys)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      .padding(.horizontal, KeyRowLayout.fillInset)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .buttonStyle(CommandTileStyle(under: state.under == item.command))
    .background {
      GeometryReader { room in
        Color.clear
          .preference(key: CommandPanelFrames.self, value: [item.command: room.frame(in: KeyRowLayout.rowSpace)])
      }
    }
    .accessibilityLabel(item.name)
    .accessibilityValue(item.spoken)
  }
}

#if DEBUG
  #Preview("The Mac's commands at a phone's width and an iPad's, Undo under the finger") {
    VStack(spacing: Spacing.l) {
      ForEach([PreviewStates.phoneWidth, 728], id: \.self) { width in
        CommandPanelView(
          state: PreviewStates.commandPanel,
          width: width,
          key: KeyRowLayout.key,
          room: .infinity,
          send: { _ in }
        )
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
