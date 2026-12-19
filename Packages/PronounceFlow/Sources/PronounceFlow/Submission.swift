import Foundation

/// The moment a query was submitted, as the phone's own data counts it (REQ-USR-1, D-276).
///
/// A query whose answer comes later, from step 7, is kept among the recent searches at this
/// moment's place, and neither it nor its answers are kept once Clear History ran after it;
/// it is not kept once the list's Clear ran after it either (D-286).
internal struct Submission: Sendable, Hashable {
    /// The time of day it was submitted.
    internal let time: Date

    /// Its place among this launch's submissions, counted from 1: the clock may give two
    /// submissions the same time, the count never does.
    internal let order: Int

    /// How often Clear History had run when it was submitted.
    internal let historyClears: Int

    /// How often the recent searches list had been emptied, by its Clear or by Clear History,
    /// when it was submitted: a query submitted before is not kept (D-286).
    internal let listClears: Int
}
