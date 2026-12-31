import SwiftUI

/// The panel of the Mac's commands over the pad while ⌘ is held, as iPadOS shows a keyboard's shortcuts while ⌘ is
/// held: its title and Close, then each command on a tile, its symbol over its name over its keys, each group in
/// balanced lines of equal cells with a rule before the next, and Quit App on a line of its own, on glass of its own
/// (``CommandPanelLayout``), across a phone's row and no wider than its cells on a wide one. The command under the
/// finger that opened it is lit in the accent, and a tap on any chooses it. Each tile tells where it stands in the
/// row's room, so the command under the finger can be found. VoiceOver reads each as a button, its keys after its name,
/// and its escape closes the panel. Where its lines don't all fit in the room above the row, as with every command on
/// at a large text size, they scroll under the title, fading at an edge that more lies past, and only the part of a
/// tile in sight is told, so a finger sliding past the panel's top never chooses a command scrolled out of it.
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
  // VoiceOver goes to the title as the panel opens, as it goes to a sheet's by itself.
  @AccessibilityFocusState private var titleIsRead: Bool

  var body: some View {
    let layout = CommandPanelLayout(
      state.groups,
      last: state.last != nil,
      width: width,
      key: key,
      room: room,
      title: titleHeight
    )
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
    // In full screen the panel stands on the Mac's screen, whose colours bare glass would take.
    .background(
      Colors.page.opacity(TalkLayout.cardGround),
      in: RoundedRectangle(cornerRadius: KeyRowLayout.panelCorner)
    )
    .glassCardApart(radius: KeyRowLayout.panelCorner)
    .onPreferenceChange(CommandPanelFrames.self) { frames in
      laidOut = frames
    }
    .onChange(of: reach, initial: true) { _, reach in
      send(.commandsLaidOut(reach))
    }
    .task {
      titleIsRead = true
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
      .modifier(ScrollEdges(most: CommandPanelLayout.line(key: key) * KeyRowLayout.panelFade))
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
      ForEach(layout.groups.indices, id: \.self) { index in
        if index > .zero {
          rule
        }
        group(layout.groups[index], layout)
      }
      if let last = state.last {
        if layout.ruleBeforeLast {
          rule
        }
        tile(last) { lastLine(last) }
          .frame(height: layout.last)
      }
    }
    .frame(width: layout.width, alignment: .leading)
  }

  // A group's commands, line by line.
  private func group(_ lines: [[CommandPanelState.Item]], _ layout: CommandPanelLayout) -> some View {
    ForEach(lines.indices, id: \.self) { index in
      HStack(spacing: .zero) {
        ForEach(lines[index]) { item in
          tile(item) { face(item) }
            .frame(width: layout.cell, height: layout.line)
        }
      }
    }
  }

  private var rule: some View {
    Divider()
      .padding(.horizontal, KeyRowLayout.panelInset)
      .frame(height: KeyRowLayout.panelRule)
  }

  // The title, and Close at the trailing end.
  private var title: some View {
    HStack(spacing: Spacing.s) {
      Text(state.title)
        .font(Typography.rowCommandsTitle)
        .lineLimit(1)
        .minimumScaleFactor(KeyRowLayout.wordLeastScale)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($titleIsRead)
      Spacer(minLength: .zero)
      Button {
        send(.closeCommands)
      } label: {
        Label(state.close, systemImage: KeyRowSymbols.close)
          .labelStyle(.iconOnly)
          .font(Typography.rowCommandsTitle)
          .frame(width: KeyRowFit.key(key), height: KeyRowFit.key(key))
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .foregroundStyle(Colors.secondaryLabel)
    }
    .padding(KeyRowLayout.panelTitlePadding)
  }

  // A command's symbol over its name over its keys.
  private func face(_ item: CommandPanelState.Item) -> some View {
    VStack(spacing: .zero) {
      Image(systemName: item.symbol)
        .font(Typography.rowKey(glyphSize * KeyRowLayout.glyphScale(item.symbol)))
        .frame(height: glyphBox)
      Text(item.name)
        .font(Typography.rowCommandName)
        .lineLimit(1)
        .minimumScaleFactor(KeyRowLayout.wordLeastScale)
      keys(item)
    }
    .padding(.horizontal, KeyRowLayout.fillInset)
  }

  // The last command's symbol, name and keys, side by side.
  private func lastLine(_ item: CommandPanelState.Item) -> some View {
    HStack(spacing: Spacing.m) {
      Image(systemName: item.symbol)
        .font(Typography.rowKey(glyphSize * KeyRowLayout.glyphScale(item.symbol)))
        .frame(width: glyphBox)
      Text(item.name)
        .font(Typography.rowLastCommand)
        .lineLimit(1)
        .minimumScaleFactor(KeyRowLayout.wordLeastScale)
      Spacer(minLength: .zero)
      keys(item)
    }
    .padding(.horizontal, KeyRowLayout.panelInset)
  }

  // A command's keys, quieter than its name but on the lit tile, whose accent leaves no room for quiet.
  private func keys(_ item: CommandPanelState.Item) -> some View {
    Text(keys: item.keys)
      .font(Typography.rowCommandKeys)
      .opacity(state.under == item.command ? 1 : KeyRowLayout.panelKeys)
      .lineLimit(1)
  }

  // A command as a button, `face` on its tile, which tells where it stands.
  private func tile(_ item: CommandPanelState.Item, @ViewBuilder face: () -> some View) -> some View {
    Button {
      send(.command(item.command))
    } label: {
      face()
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
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
