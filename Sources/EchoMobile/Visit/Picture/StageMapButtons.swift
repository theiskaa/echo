#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The two round buttons that show while Echo's keyboard is up and the view is zoomed (``ZoomMap``): Show Map, which
  /// brings the map back until the keyboard goes, and Back to Last Click, which moves only the view to where the person
  /// last clicked, never the Mac's pointer. They stand on the pad under the picture, a quiet grey, so nothing covers
  /// the words the zoom is for; with no pad, in the map's place on the overlay chips' ground, as the map is. Each is
  /// reachable across ``ZoomHintLook/reach``.
  final class StageMapButtons: UIView {
    /// The person tapped Show Map.
    var showMap: () -> Void = {}
    /// The person tapped Back to Last Click.
    var backToClick: () -> Void = {}
    private let map = UIButton(type: .system)
    private let back = UIButton(type: .system)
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
        button.isHidden = true
        addSubview(button)
      }
      map.addAction(UIAction { [weak self] _ in self?.showMap() }, for: .primaryActionTriggered)
      back.addAction(UIAction { [weak self] _ in self?.backToClick() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// How large the buttons are side by side.
    ///
    /// - Parameter count: How many show.
    /// - Returns: Their size.
    static func size(_ count: Int) -> CGSize {
      let shown = CGFloat(count)
      let width = shown * ZoomHintLook.button + max(.zero, shown - 1) * ZoomHintLook.mapInset
      return CGSize(width: width, height: ZoomHintLook.button)
    }

    /// Shows the buttons asked for, Show Map last and Back to Last Click before it.
    ///
    /// - Parameters:
    ///   - showsMap: Whether Show Map shows.
    ///   - showsBack: Whether Back to Last Click shows.
    ///   - frame: Where they stand, on the stage.
    ///   - onPad: Whether they stand on the pad, rather than on the picture.
    func show(map showsMap: Bool, back showsBack: Bool, in frame: CGRect, onPad: Bool) {
      self.frame = frame
      let side = ZoomHintLook.button
      map.isHidden = !showsMap
      back.isHidden = !showsBack
      back.frame = CGRect(x: .zero, y: .zero, width: side, height: side)
      map.frame = CGRect(x: frame.width - side, y: .zero, width: side, height: side)
      color(onPad: onPad)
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

    /// Hides both.
    func hide() {
      map.isHidden = true
      back.isHidden = true
    }

    /// Whether a finger at `point` of the stage lands on a button that shows, in its reach (``OverlayReach``).
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it does.
    func reaches(_ point: CGPoint) -> Bool {
      button(at: point) != nil
    }

    // The button that shows whose reach holds `point` of the stage, the one nearest it where two reaches meet.
    private func button(at point: CGPoint) -> UIButton? {
      [map, back]
        .filter { button in
          let reach = OverlayReach.frame(convert(button.frame, to: superview), in: superview?.bounds)
          return !button.isHidden && reach.contains(point)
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
