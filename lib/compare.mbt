///|
fn difference(code : String, location : String, message : String) -> Report {
  { diagnostics: [{ severity: Error, code, location, message, }], }
}

///|
fn layout_difference(left : Layout, right : Layout) -> Report? {
  if left.first_frame != right.first_frame ||
    left.frame_count != right.frame_count ||
    left.point_rate != right.point_rate ||
    left.analog_rate != right.analog_rate ||
    left.analog_subsamples != right.analog_subsamples {
    return Some(
      difference(
        "TIMELINE_DIFFERENCE", "layout", "frame range, sampling rates or analog samples per frame differ",
      ),
    )
  }
  if left.point_labels != right.point_labels ||
    left.point_unit != right.point_unit {
    return Some(
      difference(
        "POINT_LAYOUT_DIFFERENCE", "points", "point labels, order or unit differ",
      ),
    )
  }
  let left_channels = left.analog_channels.map(c => (c.label, c.unit))
  let right_channels = right.analog_channels.map(c => (c.label, c.unit))
  if left_channels != right_channels {
    return Some(
      difference(
        "ANALOG_LAYOUT_DIFFERENCE", "analog", "analog labels, order or units differ",
      ),
    )
  }
  None
}

///|
fn marker_matches(left : Marker, right : Marker, tolerance : Double) -> Bool {
  left.valid == right.valid &&
  (
    !left.valid ||
    (
      left.cameras == right.cameras &&
      (left.x - right.x).abs() <= tolerance &&
      (left.y - right.y).abs() <= tolerance &&
      (left.z - right.z).abs() <= tolerance &&
      (left.residual - right.residual).abs() <= tolerance
    )
  )
}

///|
/// Compare decoded motions in file order, returning the first difference.
/// Point and analog tolerances use the files' point and calibrated analog units.
/// Event tolerance is measured in seconds. Each defaults to an absolute 1e-6.
/// Layout, labels and event metadata must match exactly. Raw parameter blocks
/// and storage encodings are outside the comparison.
/// The readers' positions are preserved and only one frame per file is decoded at a time.
pub fn compare(
  left : Reader,
  right : Reader,
  point_tolerance~ : Double = 0.000001,
  analog_tolerance~ : Double = 0.000001,
  event_tolerance~ : Double = 0.000001,
) -> Report raise C3dError {
  for tolerance in [point_tolerance, analog_tolerance, event_tolerance] {
    if !finite(tolerance) || tolerance < 0.0 {
      raise invalid("comparison tolerances must be finite and nonnegative")
    }
  }
  let left_layout = left.layout()
  let right_layout = right.layout()
  if layout_difference(left_layout, right_layout) is Some(report) {
    return report
  }
  let left_events = left.events()
  let right_events = right.events()
  if left_events.length() != right_events.length() {
    return difference("EVENT_DIFFERENCE", "events", "event counts differ")
  }
  for i in 0..<left_events.length() {
    let a = left_events[i]
    let b = right_events[i]
    let same_metadata = { ..a, time: b.time, } == b
    if !same_metadata || !((a.time - b.time).abs() <= event_tolerance) {
      return difference(
        "EVENT_DIFFERENCE",
        "events[\{i}]",
        "event metadata or time differs",
      )
    }
  }
  for i in 0..<left_layout.frame_count {
    let a = left.frame(i)
    let b = right.frame(i)
    for j in 0..<a.points.length() {
      if !marker_matches(a.points[j], b.points[j], point_tolerance) {
        return difference(
          "MARKER_DIFFERENCE",
          "frames[\{i}].points[\{j}]",
          "point validity, camera mask, position or residual differs",
        )
      }
    }
    for j in 0..<a.analog.length() {
      for k in 0..<a.analog[j].length() {
        let delta = (a.analog[j][k] - b.analog[j][k]).abs()
        if !(delta <= analog_tolerance) {
          return difference(
            "ANALOG_DIFFERENCE",
            "frames[\{i}].analog[\{j}][\{k}]",
            "calibrated analog delta \{delta} exceeds \{analog_tolerance}",
          )
        }
      }
    }
  }
  { diagnostics: [], }
}
