/// What the window draws the visit's picture from, as the stage has it now.
extension StagePane {
  /// The picture's facts (``PictureFacts``): the lesson's step only while it is practised.
  var pictureFacts: PictureFacts {
    PictureFacts(
      shape: shape,
      lines: lines,
      lift: lift,
      footCover: covered.bottom,
      last: input.lastInput,
      between: between,
      trackpadRoom: input.roomIsTrackpad,
      settled: input.settled,
      lesson: input.practising ? input.lessonStep : nil,
      padPresses: padPresses,
      padLocked: input.padLocked,
      shownHeight: shownHeight,
      zoomedPad: zoomedPad,
      zoomMoves: zoomMoves
    )
  }
}
