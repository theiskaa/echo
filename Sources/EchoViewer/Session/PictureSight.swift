/// How much of the picture can be seen on this device, which decides how many pictures the shared Mac is asked for and
/// whether each is drawn. Every one that comes is decoded, so the newest shows at once as the picture comes back.
public enum PictureSight: Equatable, Sendable {
  /// It can be seen, whole or in part: as many come as the cap given says, and each is drawn.
  case seen
  /// It can't, but a small still of what is drawn may show elsewhere: the fewest come, and each is drawn.
  case still
  /// Nothing of it can: the fewest come, and none is drawn.
  case unseen
}
