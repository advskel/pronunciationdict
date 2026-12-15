/// The real pause: the task sleeps.
internal struct TaskPause: Pause {
    /// Sleeps for the time given; a cancelled sleep simply ends early.
    ///
    /// - Parameter seconds: How long.
    internal func wait(seconds: Int) async {
        try? await Task.sleep(for: .seconds(seconds))
    }
}
