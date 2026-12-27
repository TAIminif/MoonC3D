///|
fn main {
  try {
    let frames : Array[@c3d.Frame] = [
      { number: 1, points: [@c3d.Marker::new(1.0, 2.0, 3.0)], analog: [], },
      { number: 2, points: [@c3d.Marker::missing()], analog: [], },
    ]
    let trial = @c3d.Document::new(["Heel"], [], frames)
    let intel = @c3d.Reader::new(@c3d.write(trial))
    let bytes = @c3d.write(trial, processor=@c3d.Processor::Dec)
    let report = @c3d.compare(intel, @c3d.Reader::new(bytes))
    println(@c3d.report_json(report).stringify())
  } catch {
    error => abort(error.message())
  }
}
