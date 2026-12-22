import SwiftUI

/// Rows on a rounded group with thin lines between them, as in Setup and Settings, drawn in its look (``FormLook``).
/// Its title can end in words that do something for the whole group, such as looking again. It reads from its leading
/// edge wherever it stands, also on a page that centres its lines. On a page its rows are cut to its corners, so one
/// lit as it is pressed follows them.
struct FormGroup<Content: View>: View {
  var title: String?
  var footnote: String?
  var look = FormLook.window
  /// The look its title is drawn in where that isn't its rows', as a quiet one over rows that come second.
  var titleLook: FormLook?
  /// The words at the trailing end of the title's line that do something, if any; drawn with a title.
  var action: FormAction?
  /// What its rows lead with, which the lines between them start past.
  var rowsLead = RowLead.tile
  /// What the rows stand on; nil for the look's own.
  var ground: Color?
  @ViewBuilder let content: Content
  // How much the rows' tiles have grown with text, which the lines between the rows start past.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    VStack(alignment: .leading, spacing: look.titleGap) {
      if let title {
        titleLine(title)
          .padding(.leading, look.titleInset)
      }
      rows
        .environment(\.formLook, look)
        .background(ground ?? look.ground, in: RoundedRectangle(cornerRadius: Radius.group))
        .overlay {
          RoundedRectangle(cornerRadius: Radius.group)
            .strokeBorder(Colors.groupStroke, lineWidth: ControlLayout.hairline)
        }
      if let footnote {
        FormFootnote(text: footnote)
          .padding(.horizontal, look.titleInset)
      }
    }
    .multilineTextAlignment(.leading)
  }

  // The rows with lines between them, cut to the group's corners where the look says (``FormLook/clipsRows``).
  @ViewBuilder private var rows: some View {
    if look.clipsRows {
      stack
        .clipShape(RoundedRectangle(cornerRadius: Radius.group))
    } else {
      stack
    }
  }

  private var stack: some View {
    VStack(spacing: 0) {
      Group(subviews: content) { rows in
        // Each row keeps its own identity, so one coming in fades in at its place as the rows after it make room,
        // rather than the rows trading content by position.
        ForEach(rows) { row in
          if row.id != rows.first?.id {
            Divider()
              .padding(.leading, separator.leading)
              .padding(.trailing, separator.trailing)
          }
          row
        }
      }
    }
  }

  private var separator: EdgeInsets {
    let tile: CGFloat? =
      switch rowsLead {
      case .tile: look.tile
      case .device: look.deviceTile
      case .icon: IconLayout.icon
      case .nothing: nil
      }
    return look.separator(tile: tile.map { $0 * tileScale })
  }

  // The title with the words that act at its trailing end, if any. Where text grows and the two don't fit on one line,
  // the words stand under the title instead, so neither breaks inside a word.
  @ViewBuilder private func titleLine(_ title: String) -> some View {
    if let action, ControlLayout.growsWithText {
      ViewThatFits(in: .horizontal) {
        titleRow(title, action: action)
        VStack(alignment: .leading, spacing: 0) {
          titleText(title)
          titleAction(action, inLine: false)
        }
      }
    } else {
      titleRow(title, action: action)
    }
  }

  private func titleRow(_ title: String, action: FormAction?) -> some View {
    HStack(spacing: 0) {
      titleText(title)
      if let action {
        Spacer(minLength: Spacing.s)
        titleAction(action, inLine: true)
      }
    }
  }

  private func titleText(_ title: String) -> some View {
    FormTitle(title: title, look: titleLook ?? look)
  }

  // The words that act. They take a touch as tall as a small button; in the title's line, none of the line's height,
  // so the group stands where it does without them, and they keep their width as the title wraps beside them.
  private func titleAction(_ action: FormAction, inLine: Bool) -> some View {
    Button(action: action.perform) {
      Text(action.title)
        .font(Typography.callout)
        .foregroundStyle(Color.accentColor)
        .frame(minHeight: ControlLayout.smallButton)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .padding(.vertical, inLine ? -ControlLayout.smallButton / 2 : 0)
    .padding(.trailing, look.titleInset)
    .layoutPriority(1)
  }
}

#if DEBUG
  #Preview("On the window and on Settings' card, with a title and a footnote") {
    let sharing = PreviewStates.settingsSharing
    HStack(spacing: 0) {
      ForEach([FormLook.window, .card], id: \.self) { look in
        FormGroup(title: sharing.sharingTitle, footnote: PreviewStates.settingsMacs.allowed.footnote, look: look) {
          FormRow(symbol: sharing.share.symbol, title: sharing.share.title, detail: sharing.share.detail) {}
          FormRow(
            symbol: sharing.openAtLogin.symbol,
            title: sharing.openAtLogin.title,
            detail: sharing.openAtLogin.detail
          ) {}
        }
        .padding()
        .frame(width: SettingsLayout.setupWidth)
        .background(look == .window ? Colors.window : Colors.card)
      }
    }
  }

  #Preview("On a page's ground, holding each kind of row, light and dark") {
    @Previewable @State var typed = ""
    let add = PreviewStates.addMacLocalNetworkOff
    let links = PreviewStates.macLinks
    let look = FormLook.page
    LightAndDark(alignment: .top) {
      FormGroup(
        title: links.mac.name,
        footnote: links.mac.forgetDetail,
        look: look,
        action: FormAction(title: links.rename) {}
      ) {
        FormRow(symbol: links.mac.symbol, title: links.mac.name, detail: links.mac.detail) {
          Button(links.forget) {}
            .buttonStyle(.capsule(look.button, .small))
        }
        ForEach(PreviewStates.sidebarMacs.prefix(1)) { mac in
          FormRow(symbol: mac.symbol, title: mac.name, detail: mac.detail, dot: mac.dot?.color) {
            Button(add.pair) {}
              .buttonStyle(.capsule(.primary, .small))
          }
        }
        FormRow(symbol: "globe") {
          TextField(add.tailscale, text: $typed)
            .rowField()
        } trailing: {
          Button(add.pair) {}
            .buttonStyle(.capsule(.primary, .small))
            .disabled(typed.isEmpty)
        }
        if let sentence = add.localNetwork {
          NoteRow(text: sentence, action: FormAction(title: add.openSettings) {})
        }
        LookingRow(title: PreviewStates.panelLooking.lookingTitle, inset: look.rowInset.leading, height: look.rowHeight)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .padding(Spacing.xl)
      .frame(width: 600)
      .background(Colors.page)
    }
  }
#endif
