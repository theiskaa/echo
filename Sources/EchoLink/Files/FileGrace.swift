/// How long the other Mac is given to end its side of a transfer once this Mac is done with it, sending, fetching or
/// receiving: what it may still have to read or send is at most the credit window, 256 KiB, which the slowest pace,
/// 64 KB/s, carries in 4 s. Each operation decides on its own what its end is once the time runs out.
public enum FileGrace {
  /// The time given.
  public static let lingering = Duration.seconds(10)
}
