/// The curve a window's frame moves on (``FramePath``): the strong curve every move uses, or the sidebar's own spring
/// (``EchoUI/Motion/slideSpring``), so the window's edges and the sidebar's travel together.
nonisolated enum FrameCurve: Equatable {
  /// The strong curve, over the path's duration.
  case strong
  /// The sidebar's spring, which settles over the path's duration.
  case slide
}
