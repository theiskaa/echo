#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The two round buttons that show while Echo's keyboard is up and the view is zoomed (``ZoomMap``): Show Map, which
  /// brings the map back until the keyboard goes, and Back to Last Click, which moves only the view to where the person
  /// last clicked, never the Mac's pointer. They stand on the pad under the picture, a quiet grey, so nothing covers
  /// the words the zoom is for; with no pad, in the map's place on the overlay chips' ground, as the map is. Each has
  /// its own place whether the other shows or not, so neither comes under the finger that tapped the other. They fade
  /// in once the keyboard and the pad on it rest, glide with the pad's foot while they show, and fade out where they
  /// stand. Each is reachable across ``ZoomHintLook/reach``.
  final class StageMapButtons: UIView {
    /// How large the two are side by side, as they stand on the pad.
    static let pair = CGSize(width: ZoomHintLook.button * 2 + ZoomHintLook.mapInset, height: ZoomHintLook.button)
    /// The person tapped Show Map.
    var showMap: () -> Void = {}
    /// The person tapped Back to Last Click.
    var backToClick: () -> Void = {}
    private let map = UIButton(type: .system)
    private let back = UIButton(type: .system)
    // The ones that show, or are about to.
    private var shown: Set<UIButton> = []
    // Whether they are coloured for the pad; nil before they first show.
    private var drawnOnPad: Bool?

    /// Creates the buttons, hidden.
    init() {
      super.init(frame: .zero)
      for (button, symbol, name) in [
        (map, ZoomHintLook.showMapSymbol, MobileWords.showMap),
        (back, ZoomHintLook.backToClickSymbol, MobileWords.backToClick),
      ] {
        let size = UIImage.SymbolConfiguration(pointSize: ZoomHintLook.buttonSymbol, weight: .medium)
        button.setImage(UIImage(systemName: symbol, withConfiguration: size), for: .normal)
        button.layer.cornerRadius = ZoomHintLook.button / 2
        button.layer.cornerCurve = .continuous
        button.accessibilityLabel = name
        button.alpha = .zero
        addSubview(button)
      }
      map.addAction(UIAction { [weak self] _ in self?.showMap() }, for: .primaryActionTriggered)
      back.addAction(UIAction { [weak self] _ in self?.backToClick() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Shows the buttons asked for, each in its own place, and has the other go.
    ///
    /// - Parameters:
    ///   - showsMap: Whether Show Map shows.
    ///   - showsBack: Whether Back to Last Click shows.
    ///   - frame: Where the two stand on the stage, one at each end, whichever shows.
    ///   - mapLeads: Whether Show Map's end is the leading one.
    ///   - onPad: Whether they stand on the pad, rather than on the picture.
    ///   - glides: Whether those that show glide to a new place on the pad, as its foot does, rather than take it at
    ///     once, as under fingers that zoom.
    ///   - wait: How long before one that wasn't there fades in, in seconds.
    func show(
      map showsMap: Bool,
      back showsBack: Bool,
      in frame: CGRect,
      mapLeads: Bool,
      onPad: Bool,
      glides: Bool,
      after wait: Double
    ) {
      // From the pad to the picture, or across the pad under fingers, they fade in afresh rather than jump, after any
      // glide under way.
      let afresh = onPad != drawnOnPad || (onPad && !glides && frame.minX != self.frame.minX)
      let wait = afresh ? max(wait, Motion.crossFade) : wait
      if afresh {
        for button in shown {
          button.alpha = .zero
        }
        shown = []
      }
      if onPad, glides, !shown.isEmpty {
        UIView.animate(Motion.strong(Motion.crossFade)) {
          self.stand(in: frame, mapLeads: mapLeads)
        }
      } else {
        stand(in: frame, mapLeads: mapLeads)
      }
      color(onPad: onPad)
      fade(map, shows: showsMap, after: wait, afresh: afresh)
      fade(back, shows: showsBack, after: wait, afresh: afresh)
    }

    private func stand(in frame: CGRect, mapLeads: Bool) {
      self.frame = frame
      let side = CGSize(width: ZoomHintLook.button, height: ZoomHintLook.button)
      let leading = CGRect(origin: .zero, size: side)
      let trailing = CGRect(origin: CGPoint(x: frame.width - side.width, y: .zero), size: side)
      map.frame = mapLeads ? leading : trailing
      back.frame = mapLeads ? trailing : leading
    }

    /// Both go, where they stand.
    func hide() {
      fade(map, shows: false)
      fade(back, shows: false)
    }

    // Fades a button in `wait` seconds from now, or out at once: from what shows of it, or in a new place (`afresh`)
    // from nothing, as the screen still has it as it stood in the old one.
    private func fade(_ button: UIButton, shows: Bool, after wait: Double = .zero, afresh: Bool = false) {
      guard shows != shown.contains(button) else {
        return
      }
      if shows {
        shown.insert(button)
      } else {
        shown.remove(button)
      }
      var options: UIView.AnimationOptions = [.curveEaseOut, .allowUserInteraction]
      if !afresh {
        options.insert(.beginFromCurrentState)
      }
      UIView.animate(withDuration: Motion.crossFade, delay: shows ? wait : .zero, options: options) {
        button.alpha = shows ? 1 : .zero
      }
    }

    // Colours the buttons for the pad or the picture, only as they go from one to the other, not at every step of a
    // zoom.
    private func color(onPad: Bool) {
      guard onPad != drawnOnPad else {
        return
      }
      drawnOnPad = onPad
      for button in [map, back] {
        button.tintColor = UIColor(onPad ? ZoomHintLook.padInk : ZoomHintLook.ink)
        button.backgroundColor = UIColor(onPad ? ZoomHintLook.padGround : ZoomHintLook.ground)
      }
    }

    /// Whether a finger at `point` of the stage lands on a button in sight, in its reach (``OverlayReach``).
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it does.
    func reaches(_ point: CGPoint) -> Bool {
      button(at: point) != nil
    }

    // The button in sight whose reach holds `point` of the stage, the one nearest it where two reaches meet. One that
    // fades out takes its tap till it is gone, so a second tap doesn't fall through it onto the pad.
    private func button(at point: CGPoint) -> UIButton? {
      [map, back]
        .filter { button in
          let drawn = button.layer.presentation() ?? button.layer
          let reach = OverlayReach.frame(convert(button.frame, to: superview), in: superview?.bounds)
          return drawn.opacity > .zero && reach.contains(point)
        }
        .min { across($0, from: point) < across($1, from: point) }
    }

    // How far across a button's middle stands from `point` of the stage.
    private func across(_ button: UIButton, from point: CGPoint) -> CGFloat {
      abs(convert(button.center, to: superview).x - point.x)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
      guard let superview else {
        return nil
      }
      return button(at: convert(point, to: superview))
    }
  }
#endif
