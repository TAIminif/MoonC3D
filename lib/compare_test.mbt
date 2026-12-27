///|
fn comparison_reader(doc : @lib.Document) -> @lib.Reader raise @lib.C3dError {
  @lib.Reader::new(@lib.write(doc))
}

///|
test "decoded comparison matches all three processor encodings without advancing readers" {
  let original = sample_document().with_events([
    @lib.Event::new(0.01, "contact"),
  ])
  let left = comparison_reader(original)
  left.seek(1)
  for
    processor in [
      @lib.Processor::Intel,
      @lib.Processor::Dec,
      @lib.Processor::Mips,
    ] {
    let right = @lib.Reader::new(@lib.write(original, processor~))
    assert_false(@lib.compare(left, right).has_errors())
    assert_eq(left.position(), 1)
    assert_eq(right.position(), 0)
  }
}

///|
test "point comparison uses physical tolerances and detects validity and camera masks" {
  let original = sample_document()
  let frame = original.frames[0]
  let mark = frame.points[0]
  let left = comparison_reader(original)
  let shifted = original.replace_frame(0, {
    ..frame,
    points: [{ ..mark, x: mark.x + 0.125, }, frame.points[1]],
  })
  let right = comparison_reader(shifted)
  assert_false(@lib.compare(left, right, point_tolerance=0.125).has_errors())
  let report = @lib.compare(left, right, point_tolerance=0.124)
  assert_eq(report.diagnostics[0].code, "MARKER_DIFFERENCE")
  assert_eq(report.diagnostics[0].location, "frames[0].points[0]")
  for other in [@lib.Marker::missing(), { ..mark, cameras: 0, }] {
    let changed = original.replace_frame(0, {
      ..frame,
      points: [other, frame.points[1]],
    })
    assert_true(
      @lib.compare(left, comparison_reader(changed), point_tolerance=100.0).has_errors(),
    )
  }
}

///|
test "comparison reports changed calibrated sub-samples and respects analog tolerance" {
  let original = sample_document()
  let frame = original.frames[1]
  let changed = original.replace_frame(1, { ..frame, analog: [[3.0, 4.25]], })
  let left = comparison_reader(original)
  let right = comparison_reader(changed)
  assert_false(@lib.compare(left, right, analog_tolerance=0.25).has_errors())
  let report = @lib.compare(left, right)
  assert_eq(report.diagnostics[0].code, "ANALOG_DIFFERENCE")
  assert_eq(report.diagnostics[0].location, "frames[1].analog[0][1]")
}

///|
test "comparison detects a changed timeline or event and rejects invalid tolerances" {
  let original = sample_document().with_events([
    @lib.Event::new(0.01, "contact"),
  ])
  let left = comparison_reader(original)
  let cropped = comparison_reader(original.crop(0, 2))
  assert_eq(
    @lib.compare(left, cropped).diagnostics[0].code,
    "TIMELINE_DIFFERENCE",
  )
  let new_time = comparison_reader(
    original.with_events([@lib.Event::new(0.02, "contact")]),
  )
  assert_eq(
    @lib.compare(left, new_time).diagnostics[0].code,
    "EVENT_DIFFERENCE",
  )
  assert_false(@lib.compare(left, new_time, event_tolerance=0.02).has_errors())
  let renamed = comparison_reader(
    original.with_events([@lib.Event::new(0.01, "other")]),
  )
  assert_true(@lib.compare(left, renamed, event_tolerance=1.0).has_errors())
  expect_error(() => @lib.compare(left, left, point_tolerance=-1.0))
}
