/// What can be chosen in the sidebar: one of the other Macs, by its id, or what adds one.
public enum SidebarItem: Hashable, Sendable {
  /// One of the other Macs.
  case mac(String)
  /// The plus on the Mac, and the page for adding a Mac on iOS.
  case add
}
