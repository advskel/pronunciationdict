/// Which round of evidence a line was asked with, where it was not the first (REQ-REV-8, D-449).
internal enum EvidenceRound: String, Codable, Sendable {
    /// The second, with longer pieces and the articles that a page of several meanings names.
    case closer = "second"
}
