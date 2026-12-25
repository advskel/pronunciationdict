/// What the step of the pinyin table did, for the report (REQ-MRG-14, REQ-OUT-2).
internal struct PinyinCounts: Sendable, Hashable {
    /// How many entries say the table's sound first.
    internal var first = 0

    /// How many say it after their own.
    internal var second = 0

    /// How many names with a Chinese form are not pinyin and stay as they are, such as *Hsien*.
    internal var unread = 0

    /// How many sounds that only the AI gave were taken out.
    internal var replaced = 0
}
