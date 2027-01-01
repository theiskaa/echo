import SwiftUI

/// Where everything of a visit's page stands: worked out once for a draw, each part from those before it. First where
/// the picture stands, under the bar or between the rails; then the keys row's place at its foot, how far up Echo's
/// keyboard reaches, the picture's room, the cards its pad holds, the files card on the page's ground, and last where
/// the tip about the keys goes. Pure.
struct VisitLayout: Equatable, Sendable {
  /// Where the picture and the rails stand where the page gives the picture more room between them than under the bar,
  /// with the keys row at its foot (``StageStand``); nil while they stand under the bar, and while there is no visit.
  /// It holds from the visit's start, before its first picture, so that picture comes at its own size: the rails come,
  /// and the bar goes, only with it.
  let stand: StageStand?
  /// Whether the rails stand beside the picture, in the bar's place.
  let railsStand: Bool
  /// Whether the picture fills the glass, in full screen, whose sides hold what the bar and the rails do.
  let fills: Bool
  /// Whether the keys stand beside the picture rather than at its foot: on the rails, or at full screen's sides.
  let besideRail: Bool
  /// What the notes on full screen's picture keep clear of: the screen's cutouts and curved corners, and what stands at
  /// its foot; nothing on the ordinary page.
  let clear: EdgeInsets
  /// The same for the sides, but for the strip of typed text on the picture.
  let sidesClear: EdgeInsets
  /// How far in from the glass's edges what stands between full screen's sides keeps, clear of the one that reaches
  /// further in; zero on the ordinary page.
  let betweenSides: CGFloat
  /// How far in from the picture's trailing side the stats keep, clear of a camera there; zero on the ordinary page.
  let statsInset: CGFloat
  /// Where full screen's trailing side stands on the whole glass, out or away; nil where nothing does.
  let statsAside: StatsAside?
  /// Whether it is out.
  let sideIsOut: Bool
  /// How wide what opens beside the keys at full screen's sides may be: between the two sides, or up to a fold down
  /// the glass; zero on the ordinary page.
  let sidesPanel: CGFloat
  /// Whether the strip stands between full screen's sides, on a glass as low as a phone's held sideways, where they
  /// would have to shrink over it; else they stand over it, where they would anyway but on the smallest phones.
  let stripBetween: Bool
  /// Whether the strip with no keys row under it is out of sight: while the person talks, as a talk has ✕ and ✓ too,
  /// and while what else the keys open beside it would lie on it.
  let stripGivesWay: Bool
  /// The card's room from the window's sides and bottom: its inset, or the window's safe area where that is more;
  /// beside the rail, its room on the page.
  let cardInsets: EdgeInsets
  /// Where Take Control, the keys row and the strip stand at the picture's foot (``KeySlotRule``): the row beside the
  /// rail only while Echo's keyboard brings it to the foot, the place under the bar whatever stands in it, and Take
  /// Control in exactly one place: the keys row's, the trackpad under the picture, or the rail.
  let slot: KeySlot
  /// Whether the keys row may take two lines now: not while a keyboard takes the room.
  let rowStacks: Bool
  /// The height of the keys row's place as it stands now, on its one line or its two.
  let slotHeight: CGFloat
  /// The tallest the row's keys stand: at the person's text size, or shorter at larger text where a fold runs down
  /// through the row (``KeyRowFit/mostKey(_:width:cards:clear:)``).
  let mostKey: CGFloat
  /// The picture's room and what stands at its foot, as they lay out: what the window tells of them.
  let room: PictureRoom
  /// Whether the picture rests at Fit (``MobilePictureState/restsAtFit``); the row's place goes to the room's foot, or
  /// back under the picture, on the settle's own spring.
  let restsAtFit: Bool
  /// Where the strip stands across the room with no keys row under it: over Take Control as over the row's cards, which
  /// come there, so taking control moves nothing of it, and as over the row beside a fold down the room; with nothing
  /// under it, in its own column, or between full screen's sides (``stripBetween``).
  let loneStripSpan: ClosedRange<CGFloat>
  /// How far above the foot of the picture's room that strip stands before it rises: over Echo's keyboard, and over
  /// Take Control where that is in the row's place, as far as it stands above the row.
  let loneStripFoot: CGFloat
  /// How far that strip rises at Fit: as the row's empty place rises, or to stand a gap under the picture where no
  /// place stands.
  let stripRise: CGFloat
  /// The most the strip stands tall under a fold across the room, over what it stands on, so its own height never takes
  /// it over the fold and back; without end with no fold, or no room under it.
  let stripMost: CGFloat
  /// Where the files card stands on the page's ground, round the keys row's place (``GroundCardPlace``); nil
  /// where the pad holds it or the ground has no room for it, and while no picture shows.
  let filesPlace: GroundCardPlace?
  /// Whether the files card there is out of sight for now, so it never lies on what stands over the keys row: the card
  /// of the Mac's windows, which covers all of the ground there, or the panel of its commands, what the person says or
  /// a tip, where the ground is too low for both. It comes back as that goes.
  let filesGiveWay: Bool
  /// How far down the rails the files card's place at the picture's foot begins; nil with no rails.
  let filesTop: CGFloat?
  /// Whether the pad holds what the person says as they talk to type, rather than a card over the keys row.
  let padTalks: Bool
  /// Whether the open ground under the picture does, on a card over the keys row, in Touch mode.
  let groundTalks: Bool
  /// Where the trackpad under the picture stands, or would in Touch mode, in the keys row's own space, so what opens on
  /// the row covers it and none of the picture; nil where there is none.
  let cardsPlace: CGRect?
  /// The tip about the keys while the page's ground holds it; nil elsewhere, and while what opens over the row takes
  /// its place there (``KeyRowState/rowTip``).
  let groundTip: KeyRowTip?
  /// The tip about the keys that waits, as the pad or the open ground over the row has a files card and no room for
  /// both: it would stand over the row, on the pad's last room for a finger or on that card. Only one that says how to
  /// do something (``KeyRowTip/isAdvice``); nil for none.
  let waitingTip: KeyRowTip?
  /// Whether the keys row or the strip of typed text lies on the Mac's picture, which their glass alone would show
  /// through their signs and words: between the rails and in full screen, and under the bar where Echo's keyboard
  /// brings them up over the picture's foot, as on a folded Duo.
  let rowOnPicture: Bool
  /// How much of the picture's foot the tip over the keys row covers, at the tallest a tip stands
  /// (``NoteCardLayout/leastUnder(at:)``): as much as leaves the way into full screen its place on the picture.
  let tipCover: CGFloat
  /// The keys row while it shows: not once the command palette comes, as it holds the picture's input, so the row goes
  /// as the palette and its keyboard come, on their curve. Its tip goes to the pad where that holds the visit's notes,
  /// and to the page's ground where that has the room.
  let keys: KeyRowState?

  /// Where a finger finds the keys: nowhere while the person talks to type, as their cards stand out of sight then.
  var touchedKeys: KeysHome? {
    keys?.talk == nil ? slot.keys : nil
  }

  /// The keys as the rail beside the picture has them: none while Echo's keyboard has them at the picture's foot.
  var railKeys: KeyRowState? {
    slot.row ? nil : keys
  }

  /// Works the page out.
  ///
  /// - Parameters:
  ///   - state: What the window draws.
  ///   - page: The page's whole size, its safe area and the bar's room included.
  ///   - insets: The window's own safe area, without the keyboard's room.
  ///   - reserved: The places the display reserves on the whole page, in its space, as a camera's.
  ///   - whole: The picture's whole room, as it lays out.
  ///   - divisions: The places where the display divides, in that room's space, while the device is partly open.
  ///   - key: A key's height at the text's size.
  ///   - keyboard: How far up the window's foot Echo's own keyboard reaches; zero while it is down.
  ///   - strip: The strip of typed text's height, as it last laid out: asked for only where the strip takes room, so a
  ///     strip that stands alone draws no page again as it grows.
  ///   - paletteRisen: Whether the command palette is in sight or coming into it.
  ///   - typeSize: The text's size.
  init(
    state: MobileMainState,
    page: CGSize,
    insets: EdgeInsets,
    reserved: [CGRect] = [],
    whole: CGSize,
    divisions: [CGRect] = [],
    key: CGFloat = KeyRowLayout.key,
    keyboard: CGFloat = .zero,
    strip: @autoclosure () -> CGFloat = .zero,
    paletteRisen: Bool = false,
    at typeSize: DynamicTypeSize = .large
  ) {
    let picture = state.picture
    let showsPicture = state.stage == .picture
    restsAtFit = picture?.restsAtFit ?? true

    fills = state.fullScreen != nil
    let across = PictureRoom.fold(divisions, height: whole.height)
    // In full screen the picture lies over any fold, as the Mac's own screen has none.
    let foldAcross = fills ? nil : across
    stand =
      state.bar == nil || fills
      ? nil
      : StageStand.rail(
        page: page,
        insets: insets,
        reserved: reserved,
        key: key,
        row: KeyRowFit.height(key: key),
        leftHanded: picture?.padPlaces.leftHanded ?? false
      )
    railsStand = showsPicture && stand != nil
    besideRail = stand != nil || fills
    filesTop = stand?.filesTop(display: picture?.shape, rests: restsAtFit, key: key)
    cardInsets = fills ? EdgeInsets() : Self.cardInsets(stand, page: page, insets: insets)
    let sides = fills ? FullScreenLayout.sides(page: page, insets: insets, reserved: reserved) : EdgeInsets()
    // The page's first pass has no width yet.
    let rowWidth = max(.zero, whole.width - sides.leading - sides.trailing)
    let foldDown = KeyRowParting.fold(divisions.map { $0.offsetBy(dx: -sides.leading, dy: .zero) }, width: rowWidth)

    // By the person's cards alone, so the place is as tall with the row, the watching bar or nothing in it.
    let cards = picture?.rowCards ?? KeyRowCards(left: [], middle: [], right: [])
    let rowKey = KeyRowFit.mostKey(key, width: rowWidth, cards: cards, clear: foldDown)
    func row(stacks: Bool) -> KeyRowFit.Layout {
      KeyRowFit.layout(width: rowWidth, key: rowKey, cards: cards, stacks: stacks, clear: foldDown)
    }
    mostKey = rowKey
    rowStacks = !besideRail && keyboard == .zero
    let rowNow = row(stacks: rowStacks)
    let rowAtRest = row(stacks: !besideRail).height
    slotHeight = rowNow.height

    // Whether the trackpad stands under the picture is asked with the row's place in the room at the row's own height,
    // as the deck stands the same with the row, the bar or nothing in it, from the first frame, and by the shape the
    // room is laid out by, zoomed past Fit as at it.
    let side = stand?.side ?? (fills ? .leading : nil)
    let deckRoom = PictureRoom(
      whole: whole,
      row: rowAtRest,
      rail: side,
      deck: picture?.trackpadRoom ?? false,
      fold: foldAcross,
      fills: fills
    )
    slot = KeySlotRule.slot(
      keys: picture?.watching?.row ?? (!paletteRisen && state.keys != nil),
      watching: picture?.watching != nil,
      underBar: !besideRail,
      keyboardUp: keyboard > .zero,
      deck: deckRoom.hasDeck(display: picture?.roomShape ?? .zero)
    )

    // How far up from the foot of the picture's room Echo's keyboard reaches, with the gap the row keeps over a full
    // one.
    let rests = max(.zero, keyboard - cardInsets.bottom) + MainLayout.rowGap(over: keyboard, row: slot.stands)
    // The strip takes room over the row while it shows, with the lift under it: none in the row's empty place, which it
    // stands in, but where a fold runs across the room, as the strip takes that place down to the room's foot, where it
    // has the room to grow clear of the crease.
    let stripTakesRoom = state.strip != nil && (slot.stripOver || foldAcross != nil)
    let stripTakes = stripTakesRoom ? strip() + KeyRowLayout.lift : .zero
    // In full screen with no keyboard up it lies on the picture, which stays where it is and fills the glass.
    let stripFloats = fills && keyboard == .zero
    let stripStands = stripFloats ? sides.bottom : rests + (slot.stands ? slotHeight : .zero) + KeyRowLayout.lift
    let stripFoot = whole.height - stripStands
    let underFold = across.map { stripFoot - KeyRowLayout.panelMargin - $0.upperBound } ?? .zero
    stripMost = underFold > .zero ? underFold : .infinity
    room = PictureRoom(
      whole: whole,
      row: slot.stands ? slotHeight : nil,
      rowAtRest: rowAtRest,
      keyboard: rests,
      strip: stripFloats ? .zero : stripTakes,
      rail: side,
      deck: picture?.trackpadRoom ?? false,
      fold: foldAcross,
      foldDown: fills ? nil : foldDown,
      fills: fills
    )
    let notesFoot = room.foot + (stripFloats && stripTakes > .zero ? stripTakes + sides.bottom : .zero)
    clear = fills ? FullScreenLayout.clear(sides, insets: insets, foot: notesFoot) : EdgeInsets()
    sidesClear = fills ? FullScreenLayout.clear(sides, insets: insets, foot: room.foot) : EdgeInsets()
    let rail = RailLayout.width(key: key) + RailLayout.gap
    betweenSides = fills ? max(sides.leading, sides.trailing) + rail : .zero
    statsInset = sides.trailing
    let between = whole.width - betweenSides * 2
    let beside = foldDown.map { min($0.lowerBound, rowWidth - $0.upperBound) - rail } ?? rowWidth - rail * 2
    sidesPanel = fills ? max(.zero, min(FullScreenLayout.panelWidth, beside)) : .zero
    stripBetween =
      stripFloats && whole.height <= FullScreenLayout.tall && between >= TypingRowLayout.leastBesideFold
    let sidesFoot = stripBetween ? .zero : clear.bottom - sidesClear.bottom
    sideIsOut = state.fullScreen?.trailing?.isOut == true
    statsAside =
      state.fullScreen?.trailing != nil
      ? StatsAside(
        width: rail,
        top: FullScreenLayout.sidesTop(
          state.fullScreen,
          cards: RailKeys.cards(cards),
          swapped: state.keys?.swapped == true,
          windows: state.windowItems?.windows != nil,
          key: key,
          height: whole.height,
          clear: sidesClear,
          foot: sidesFoot
        )
      )
      : nil
    stripGivesWay = state.keys?.talk != nil || state.keys?.isOpen == true && (railsStand || stripBetween)

    // Parted at a fold, the files card stands past it, before the row's last cards.
    let laneEnd = KeyRowParting.laneEnd(rowNow, in: rowWidth, fold: foldDown)
    let stripSpan = KeyRowParting.strip(rowNow, in: rowWidth, fold: foldDown)
    let cardsSpan = laneEnd == nil ? KeyRowParting.span(rowNow, in: rowWidth, fold: foldDown) : stripSpan
    let overRow = slot.take == .slot || foldDown != nil
    let edge = stripBetween && !overRow ? betweenSides : sides.leading
    let span = overRow ? stripSpan : TypingRowLayout.column(in: stripBetween ? between : rowWidth)
    loneStripSpan = span.lowerBound + edge...span.upperBound + edge
    loneStripFoot =
      stripFloats ? sides.bottom : rests + (slot.take == .slot ? slotHeight : .zero) + KeyRowLayout.lift
    stripRise = restsAtFit || room.rowTop != nil ? room.rowRise(display: picture?.shape ?? .zero) : .zero

    let card = PictureCardLayout(
      size: room.fitting,
      room: room,
      besideRail: besideRail,
      watched: slot.watchedPad,
      state: picture,
      tip: state.keys?.tip,
      talk: state.keys?.talk,
      at: typeSize
    )
    let held = card.held
    padTalks = held.talk
    let rowStand = room.rowStand(display: picture?.shape ?? .zero, rests: restsAtFit)
    let ground = card.pad == nil && !besideRail ? card.deck : nil
    groundTalks = ground != nil
    let under = card.pad ?? ground
    cardsPlace = under?.offsetBy(dx: .zero, dy: -rowStand)
    // What stands in the row's place: the row, also while it makes way for the command palette, so the files card stays
    // where it is; the watching bar; or the strip.
    let hasCards = slot.row || paletteRisen && state.keys != nil || slot.take == .slot
    filesPlace =
      showsPicture && !besideRail && !held.files
      ? GroundCardPlace.place(
        in: room,
        display: picture?.shape ?? .zero,
        rests: restsAtFit,
        keys: hasCards ? cardsSpan : state.strip == nil ? nil : loneStripSpan,
        fold: foldDown,
        laneEnd: hasCards ? laneEnd : nil,
        at: typeSize,
        key: rowKey
      )
      : nil

    let holdsTip = slot.row && filesPlace?.holdsTip(at: typeSize) == true
    groundTip = holdsTip ? state.keys?.rowTip : nil
    // The ground over the row, and whether it is too low for the tip as well.
    let filesOver = filesPlace.flatMap { !$0.inLine && $0.frame.minY < rowStand ? $0 : nil }
    let crowded = filesOver?.holdsTip(at: typeSize) == false
    let files = card.files || crowded && picture?.chrome.transfer != nil
    let waits = files && !held.notes && state.keys?.tip?.isAdvice == true
    waitingTip = waits ? state.keys?.tip : nil
    var keys = paletteRisen ? nil : state.keys
    if held.notes || groundTip != nil || waits {
      keys?.tip = nil
    }
    self.keys = keys
    let taken = filesOver.map { Self.taken(by: keys, over: $0, width: rowWidth, key: rowKey, at: typeSize) } ?? .zero
    let left = (filesOver?.frame.height ?? .zero) - CornerCardLayout.leastUnder(at: typeSize)
    filesGiveWay = slot.row && taken > max(left, .zero)
    let foot = card.picture.maxY - (picture?.lift ?? .zero)
    rowOnPicture = besideRail || rowStand - stripTakes < foot
    if slot.row, !fills, keys?.rowTip != nil {
      let tipFoot = rowStand - max(KeyRowLayout.lift, room.crease) - stripTakes
      let covered = foot - tipFoot + NoteCardLayout.leastUnder(at: typeSize)
      let shown = min(foot, card.picture.height)
      tipCover = max(.zero, min(covered, shown - ViewerLayout.soundFoot))
    } else {
      tipCover = .zero
    }
  }

  // How tall what stands over the keys row is on the ground there: what the person says at its tallest, the windows'
  // card, which covers all of it, the panel of the commands, or a tip the ground doesn't hold itself.
  private static func taken(
    by keys: KeyRowState?,
    over ground: GroundCardPlace,
    width: CGFloat,
    key: CGFloat,
    at size: DynamicTypeSize
  ) -> CGFloat {
    if let talk = keys?.talk {
      return TalkLayout.height(lines: TalkLayout.cardLines, at: size, words: talk.size)
    }
    if keys?.windows != nil {
      return ground.frame.height
    }
    if let panel = keys?.panel {
      return CommandPanelLayout.tall(panel, width: width, key: key)
    }
    return keys?.rowTip == nil ? .zero : NoteCardLayout.leastUnder(at: size)
  }

  // Beside the rails, the picture's room on the page.
  private static func cardInsets(_ stand: StageStand?, page: CGSize, insets: EdgeInsets) -> EdgeInsets {
    guard let stand else {
      return EdgeInsets(
        top: .zero,
        leading: max(WindowChrome.cardInset, insets.leading),
        bottom: max(WindowChrome.cardInset, insets.bottom),
        trailing: max(WindowChrome.cardInset, insets.trailing)
      )
    }
    return EdgeInsets(
      top: stand.picture.minY,
      leading: stand.picture.minX,
      bottom: page.height - stand.picture.maxY,
      trailing: page.width - stand.picture.maxX
    )
  }
}
