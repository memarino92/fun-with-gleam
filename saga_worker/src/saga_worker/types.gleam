pub type BusEvent {
  StartBatch(run_id: String, item_names: List(String))
  ResumePending
}
