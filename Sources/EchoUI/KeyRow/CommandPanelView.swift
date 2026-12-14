import SwiftUI

/// The panel of the Mac's commands over the pad while ⌘ is held, as iPadOS shows a keyboard's shortcuts while ⌘ is
/// held: its title and Close, then each command on a tile, its symbol over its name over its keys, in balanced lines of
/// equal cells on glass of its own (``KeyRowFit/lines(_:cells:)``), across a phone's row and no wider than its cells on
/// a wide one. The command under the finger that opened it is lit in the accent, and a tap on any chooses it. Each tile
/// tells where it stands in the row's room, so the command under the finger can be found. VoiceOver reads each as a
/// button, its keys after its name, and its escape closes the panel. Where its lines don't all fit in the room above
/// the row, as with every command on at a large text size, they scroll under the title (``KeyRowFit``), and only the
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
  // Where the lines show in the row's room while they scroll; nil while they all show.
  @State private var inSight: CGRect?

  var body: some View {
    let lines = KeyRowFit.lines(state.items, cells: KeyRowFit.panelColumns(width: width, key: key))
    let cell = KeyRowFit.panelCell(width: width, key: key, lines: lines)
    let scroll = KeyRowFit.panelScroll(lines: lines.count, key: key, room: room, title: titleHeight)
    VStack(alignment: .leading, spacing: .zero) {
      title
        .frame(width: cell * CGFloat(lines.first?.count ?? .zero))
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          titleHeight = height
        }
      if let scroll {
        ScrollView(.vertical) {
          tiles(lines, cell: cell)
        }
        .scrollIndicators(.visible)
        .frame(height: scroll)
        .onGeometryChange(for: CGRect.self) { proxy in
          proxy.frame(in: KeyRowLayout.rowSpace)
        } action: { frame in
          inSight = frame
        }
        .onDisappear {
          inSight = nil
        }
      } else {
        tiles(lines, cell: cell)
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCardApart(radius: KeyRowLayout.panelCorner)
    .onPreferenceChange(CommandPanelFrames.self) { frames in
      laidOut = frames
    }
    .onChange(of: told, initial: true) { _, told in
      send(.commandsLaidOut(told))
    }
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { send(.closeCommands) }
  }

  // Where each tile stands, told to the row: the part of it in sight, none for a tile scrolled out of it.
  private var told: [MacCommand: CGRect] {
    guard let inSight else {
      return laidOut
    }
    return laidOut.compactMapValues { frame in
      let part = frame.intersection(inSight)
      return part.isEmpty ? nil : part
    }
  }

  // The commands, line by line, on cells of one width.
  private func tiles(_ lines: [[CommandPanelState.Item]], cell: CGFloat) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(lines.indices, id: \.self) { index in
        HStack(spacing: .zero) {
          ForEach(lines[index]) { item in
            tile(item)
              .frame(width: cell, height: KeyRowFit.panelLine(key: key))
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
