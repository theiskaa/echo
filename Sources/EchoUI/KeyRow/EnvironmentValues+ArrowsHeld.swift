#if DEBUG
  import SwiftUI

  extension EnvironmentValues {
    /// Whether the keys row draws its arrows' joystick held, with its dial up, though no finger is on it, as a sample
    /// shows it.
    @Entry var arrowsHeld = false
  }
#endif
