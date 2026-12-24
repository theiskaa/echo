import Testing

@testable import EchoUI

struct LessonFigureTests {
  @Test(
    "a gesture nobody does plays a while, then slows to a stand at the moment that says it best, without a jump",
    arguments: PadGesture.allCases
  )
  func comesToStand(_ gesture: PadGesture) {
    let frame = 1.0 / 60
    let begins = LessonFigure.plays * LessonFigure.loop
    let stands = begins + (LessonFigure.still(gesture) + LessonFigure.slowing) * LessonFigure.loop
    let last = stride(from: begins, through: stands, by: frame)
      .map { LessonFigure.phase(gesture, after: $0) }
    let steps = zip(last, last.dropFirst())
      .map { $1 - $0 }
    let neverFaster = zip(steps, steps.dropFirst())
      .allSatisfy { $1 < $0 + 1e-9 }
    #expect(last.first == 0)
    #expect(steps.allSatisfy { $0 > 0 })
    #expect(neverFaster)
    #expect(!LessonFigure.hasPlayed(gesture, after: stands - frame))
    #expect(LessonFigure.hasPlayed(gesture, after: stands + frame))
    #expect(abs(LessonFigure.phase(gesture, after: stands - frame) - LessonFigure.still(gesture)) < 0.001)
    #expect(LessonFigure.phase(gesture, after: stands + frame) == LessonFigure.still(gesture))
  }
}
