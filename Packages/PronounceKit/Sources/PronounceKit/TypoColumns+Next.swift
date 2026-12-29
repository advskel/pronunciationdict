/// Which letters can still lead a path to a match once its column has no edit left, so that the
/// walk looks at a few letters and not at every key beside them (REQ-SRCH-2, P-DEV-3).
extension TypoColumns {
    /// The most letters that `nextLetters(after:limit:into:)` gives for one cell of a column: one
    /// that goes on with the query, two for a swap or a moved letter begun a letter before, and
    /// one for a moved letter begun two before.
    private static let mostForCell = 4

    /// The most letters that `nextLetters(after:limit:into:)` gives.
    ///
    /// - Parameter edits: The most edits allowed.
    /// - Returns: The number.
    internal static func mostNextLetters(edits: Int) -> Int {
        (edits + 1 + edits) * mostForCell
    }

    /// The cheapest cost that a swap or a moved letter begun before a letter can still give.
    ///
    /// - Parameters:
    ///   - depth: The depth of the path before the letter.
    ///   - letter: The letter, which the path does not have yet.
    /// - Returns: The cost, or unreachable when none is begun.
    internal func begunCost(_ depth: Int, letter: UInt32) -> Int32 {
        let swapped = Int32(KitConstants.cheapEditCost)
        let moved = Int32(KitConstants.movedLetterCost)
        var lowest = Self.unreachable
        for count in counts(at: depth, following: 1 + 1) {
            let isNext = query[count + 1] == letter
            if isNext, query[count] != letter {
                lowest = min(lowest, openCost(depth, count) + swapped)
            } else if isNext || isThird(letter, after: count) {
                lowest = min(lowest, openCost(depth, count) + moved)
            }
        }
        guard depth > 0 else {
            return lowest
        }
        let last = path[depth - 1]
        for count in counts(at: depth - 1, following: Self.turned)
        where lastTurned(count, first: last, second: letter) != nil {
            lowest = min(lowest, openCost(depth - 1, count) + moved)
        }
        return lowest
    }

    /// The letters that lead on from a path whose column has used every edit: those that go on with
    /// the query, and those that end a swap or a moved letter begun before.
    ///
    /// - Parameters:
    ///   - depth: The path's depth.
    ///   - limit: The highest cost that is still of use.
    ///   - letters: Room for `mostNextLetters(edits:)` letters.
    /// - Returns: How many letters were written, each once.
    internal func nextLetters(
        after depth: Int, limit: Int32, into letters: UnsafeMutableBufferPointer<UInt32>
    ) -> Int {
        var found = 0
        func add(_ letter: UInt32) {
            if !letters[..<found].contains(letter) {
                letters[found] = letter
                found += 1
            }
        }
        for count in counts(at: depth, following: 1) where lastCost(depth, count) <= limit {
            add(query[count])
        }
        guard depth > 0 else {
            return found
        }
        let last = path[depth - 1]
        for count in counts(at: depth - 1, following: 1 + 1)
        where openCost(depth - 1, count) < Self.unreachable {
            if query[count + 1] == last {
                // A swap, or the first of three letters turned.
                add(query[count])
                if count + 1 + 1 < query.count {
                    add(query[count + 1 + 1])
                }
            } else if isThird(last, after: count) {
                add(query[count])
            }
        }
        guard depth > 1 else {
            return found
        }
        let before = path[depth - 1 - 1]
        for count in counts(at: depth - 1 - 1, following: Self.turned)
        where openCost(depth - 1 - 1, count) < Self.unreachable {
            if let letter = lastTurned(count, first: before, second: last) {
                add(letter)
            }
        }
        return found
    }

    /// Whether a letter is the query's third after some of its code points.
    ///
    /// - Parameters:
    ///   - letter: The letter.
    ///   - count: How many of the query's code points.
    /// - Returns: False when the query ends before.
    private func isThird(_ letter: UInt32, after count: Int) -> Bool {
        count + 1 + 1 < query.count && query[count + 1 + 1] == letter
    }

    /// The third letter of a path that has two of three letters of the query, turned (D-507).
    ///
    /// - Parameters:
    ///   - count: How many of the query's code points come before the three.
    ///   - first: The path's first letter of the three.
    ///   - second: Its second.
    /// - Returns: The letter, or nil when the two are not the query's, turned.
    private func lastTurned(_ count: Int, first: UInt32, second: UInt32) -> UInt32? {
        let typed = (query[count], query[count + 1], query[count + 1 + 1])
        if first == typed.1, second == typed.2 {
            return typed.0
        }
        return first == typed.2 && second == typed.0 ? typed.1 : nil
    }
}
