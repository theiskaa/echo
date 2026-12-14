import EchoUI
import QuartzCore

extension CASpringAnimation {
  /// The sidebar's spring (``Motion/slideSpring``) for Core Animation: the same mass, stiffness and damping, lasting
  /// until it has settled.
  static var slide: CASpringAnimation {
    let spring = Motion.slideSpring
    let animation = CASpringAnimation()
    animation.mass = spring.mass
    animation.stiffness = spring.stiffness
    animation.damping = spring.damping
    animation.duration = spring.settlingDuration
    return animation
  }
}
