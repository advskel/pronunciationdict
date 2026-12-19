/// When a submit's answer counts as shown, so that VoiceOver moves to it (REQ-A11Y-1, D-331).
extension SearchModel {
    /// Counts the answer of the latest lookup once it is on screen, so that VoiceOver moves to
    /// it (REQ-A11Y-1, D-331); a later change to the same lookup's answer is not counted again.
    internal func noteAnswer() {
        guard content.answersSubmit, answeredLookup != latest else {
            return
        }
        answeredLookup = latest
        answersShown += 1
    }
}
