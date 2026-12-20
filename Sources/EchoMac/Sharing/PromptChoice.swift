/// What the person has set on the prompt so far: control and Remember on, as the design has them, and Unlock off,
/// until they change one.
struct PromptChoice: Equatable {
  var control = true
  var remember = true
  var unlock = false

  /// Whether the prompt offers Unlock: only for a device that will be remembered and may control this Mac, as one let
  /// in once, or one that only watches, never unlocks it.
  var offersUnlock: Bool {
    control && remember
  }

  /// Whether the device allowed may unlock this Mac from its lock screen: only as chosen, and only where offered.
  var unlocks: Bool {
    unlock && offersUnlock
  }
}
