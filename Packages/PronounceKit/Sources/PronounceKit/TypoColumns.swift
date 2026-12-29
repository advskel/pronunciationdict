/// The edit costs of a typed query against a path of letters, one column of cells for each letter
/// of the path (REQ-SRCH-2, REQ-SRCH-3, D-236).
///
/// Each cell holds, for a number of the query's code points and for each number of edits up to the
/// limit, the cheapest cost in half-points of turning them into the path. The limit counts edits
/// and the costs only rank (P-SRCH-3), so a cell keeps a cost for each count. Only the cells
/// within the allowed edits of the diagonal exist, since only an insertion or a deletion moves off
/// it, with a margin on both sides that stays unreachable.
///
/// The memory is taken once and freed by `deallocate()`, so that a search copies nothing (P-DEV-3).
internal struct TypoColumns {
    /// What a column says as a whole.
    internal struct Summary {
        /// A column without a cell.
        internal static let empty = Self(
            whole: unreachable, lowest: unreachable, hasEditsLeft: false)

        /// The cheapest cost that uses the whole query.
        internal var whole: Int32

        /// The cheapest cell.
        internal var lowest: Int32

        /// Whether some cell has an edit left.
        internal var hasEditsLeft: Bool
    }

    /// The letter a column is for, and what it costs.
    private struct Step {
        /// The column's depth, one more than the path's before it.
        let depth: Int

        /// The letter.
        let letter: UInt32

        /// What the letter adds as a first letter that is not the query's (P-SRCH-4).
        let first: Int32

        /// What inserting it costs.
        let insertion: Int32

        /// Its neighbors on the keyboard, as bits.
        let neighbors: UInt32
    }

    /// A cell that an edit of several letters starts from, and the edit's cost.
    private struct Origin {
        /// No edit: the first cell, in the margin, is always unreachable.
        static let nowhere = Self(place: 0, cost: 0)

        /// The place of the cell for no edits.
        let place: Int

        /// The cost.
        let cost: Int32
    }

    /// A cost too high for any match, low enough that adding a few costs to it cannot overflow.
    internal static let unreachable: Int32 = 1 << 20

    /// The value of the letter a, the first with neighbors on the keyboard.
    private static let letterA = UInt32(("a" as Unicode.Scalar).value)

    /// The letters a to z, as bits of a mask.
    private static let letterCount: UInt32 = 26

    /// For each letter from a to z, its neighbors on the keyboard as bits (P-SRCH-9).
    private static let neighborMasks: [UInt32] = (0..<letterCount).map { offset in
        let letter = Character(Unicode.Scalar(letterA + offset) ?? " ")
        let neighbors = (KitConstants.keyboardNeighbors[letter] ?? "").unicodeScalars
        return neighbors.reduce(0) { mask, neighbor in mask | (1 << (neighbor.value - letterA)) }
    }

    /// The letters that a letter moved two places turns, itself included (D-507).
    internal static let turned = 3

    /// The query's search key, as code points.
    internal let query: UnsafeMutableBufferPointer<UInt32>

    /// The code points of the path.
    internal let path: UnsafeMutableBufferPointer<UInt32>

    /// The most edits allowed (P-SRCH-3).
    internal let edits: Int

    /// What deleting each of the query's code points costs: less after the same letter.
    private let deletions: UnsafeMutableBufferPointer<Int32>

    /// The columns of the path, one after another, from the empty path down.
    private let cells: UnsafeMutableBufferPointer<Int32>

    /// The cells for one number of the query's code points: one for each number of edits.
    private let stride: Int

    /// The cells of a column.
    private let width: Int

    /// Takes the memory and fills the column of the empty path.
    ///
    /// - Parameters:
    ///   - query: The query's search key, as code points; not empty.
    ///   - edits: The most edits allowed.
    internal init(query: [UInt32], edits: Int) {
        // A path longer than the query by more than the edits has no cell, and one letter more is
        // the last that is tried.
        let depths = query.count + edits + 1 + 1
        // The cells beside the diagonal and one on it, and the margins.
        stride = edits + 1
        width = (edits + 1 + edits + 1 + 1) * stride
        self.edits = edits
        self.query = .allocate(capacity: query.count)
        _ = self.query.initialize(from: query)
        path = .allocate(capacity: depths)
        path.initialize(repeating: 0)
        // P-SRCH-4: one of two same letters side by side deleted is cheap, the one after the
        // typed same letter, so deleting both costs 0.5 and 1.0, as inserting both does (R3-33).
        deletions = .allocate(capacity: query.count)
        _ = deletions.initialize(
            from: query.indices.map { place in
                let isDoubled = place > 0 && query[place - 1] == query[place]
                return Int32(isDoubled ? KitConstants.cheapEditCost : KitConstants.editCost)
            })
        cells = .allocate(capacity: depths * width)
        cells.initialize(repeating: Self.unreachable)
        var cost: Int32 = 0
        for count in 0...min(query.count, edits) {
            cells[place(0, count) + count] = cost
            if count < query.count {
                cost += deletions[count]
            }
        }
    }

    /// Frees the memory; nothing may be read after it.
    internal func deallocate() {
        query.deallocate()
        path.deallocate()
        deletions.deallocate()
        cells.deallocate()
    }

    /// The numbers of the query's code points that a column has cells for.
    ///
    /// - Parameters:
    ///   - depth: The column's depth.
    ///   - following: How many more code points the query must have after them.
    /// - Returns: The numbers, or none.
    internal func counts(at depth: Int, following: Int) -> Range<Int> {
        let lower = max(0, depth - edits)
        return lower..<max(lower, min(query.count - following, depth + edits) + 1)
    }

    /// The place of the cell for some of the query's code points and no edits; those for more
    /// edits follow it.
    ///
    /// - Parameters:
    ///   - depth: The column's depth.
    ///   - count: How many of the query's code points, within one of the column's.
    /// - Returns: The place.
    private func place(_ depth: Int, _ count: Int) -> Int {
        depth * width + (count - depth + edits + 1) * stride
    }

    /// The cost in the cell that has used every edit.
    ///
    /// - Parameters:
    ///   - depth: The column's depth.
    ///   - count: How many of the query's code points, one of the column's.
    /// - Returns: The cost.
    internal func lastCost(_ depth: Int, _ count: Int) -> Int32 {
        cells[place(depth, count) + edits]
    }

    /// The cheapest cost with an edit left, from which another edit can start.
    ///
    /// - Parameters:
    ///   - depth: The column's depth.
    ///   - count: How many of the query's code points, one of the column's.
    /// - Returns: The cost.
    internal func openCost(_ depth: Int, _ count: Int) -> Int32 {
        let base = place(depth, count)
        var lowest = Self.unreachable
        for used in 0..<edits {
            lowest = min(lowest, cells[base + used])
        }
        return lowest
    }

    /// Fills the column for the path with one more code point, which the path itself gets only
    /// when the walk goes down it.
    ///
    /// - Parameters:
    ///   - depth: The column's depth, one more than the path's.
    ///   - letter: The code point.
    /// - Returns: What the column says.
    internal func fill(_ depth: Int, letter: UInt32) -> Summary {
        let offset = letter &- Self.letterA
        let first = depth == 1 && letter != query[0] ? KitConstants.firstLetterCost : 0
        // P-SRCH-4: a letter inserted beside the same letter is a cheap edit.
        let isDoubled = depth > 1 && path[depth - 1 - 1] == letter
        let insertion = isDoubled ? KitConstants.cheapEditCost : KitConstants.editCost
        let step = Step(
            depth: depth,
            letter: letter,
            first: Int32(first),
            insertion: Int32(insertion + first),
            neighbors: offset < Self.letterCount ? Self.neighborMasks[Int(offset)] : 0
        )
        var summary = Summary.empty
        for count in counts(at: depth, following: 0) {
            let lowest = fillCells(step, count: count, hasEditsLeft: &summary.hasEditsLeft)
            summary.lowest = min(summary.lowest, lowest)
            if count == query.count {
                summary.whole = lowest
            }
        }
        return summary
    }

    /// Fills the cells of a column for one number of the query's code points, from the cells
    /// before them (REQ-SRCH-3, P-SRCH-4).
    ///
    /// - Parameters:
    ///   - step: The column's letter.
    ///   - count: How many of the query's code points.
    ///   - hasEditsLeft: Set when one of the cells is reachable with an edit left.
    /// - Returns: The cheapest of them.
    private func fillCells(_ step: Step, count: Int, hasEditsLeft: inout Bool) -> Int32 {
        let own = place(step.depth, count)
        let above = place(step.depth - 1, count)
        let isMatch = count > 0 && query[count - 1] == step.letter
        let kept = isMatch ? place(step.depth - 1, count - 1) : 0
        let deletion = count > 0 ? deletions[count - 1] : 0
        let changed = isMatch || count == 0 ? .nowhere : substitution(step, count: count)
        let swapped = isMatch ? .nowhere : swap(step, count: count)
        let moved = move(step, count: count)
        var lowest = Self.unreachable
        for used in 0...edits {
            var cost = cells[kept + used] + step.first
            if used > 0 {
                let before = used - 1
                cost = min(cost, cells[above + before] + step.insertion)
                cost = min(cost, cells[own - stride + before] + deletion)
                cost = min(cost, cells[changed.place + before] + changed.cost)
                cost = min(cost, cells[swapped.place + before] + swapped.cost)
                cost = min(cost, cells[moved.place + before] + moved.cost)
            }
            cost = min(cost, Self.unreachable)
            cells[own + used] = cost
            lowest = min(lowest, cost)
            hasEditsLeft = hasEditsLeft || (used < edits && cost < Self.unreachable)
        }
        return lowest
    }

    /// The query's last letter typed for the column's.
    ///
    /// - Parameters:
    ///   - step: The column's letter, not that of the query.
    ///   - count: How many of the query's code points, at least one.
    /// - Returns: Where the edit starts, and its cost.
    private func substitution(_ step: Step, count: Int) -> Origin {
        let offset = query[count - 1] &- Self.letterA
        let isSlip = offset < Self.letterCount && step.neighbors & (1 << offset) != 0
        let cost = isSlip ? KitConstants.cheapEditCost : KitConstants.editCost
        // D-506: a slip from the first letter to a neighboring key adds nothing.
        let first = isSlip && count == 1 ? 0 : step.first
        return Origin(place: place(step.depth - 1, count - 1), cost: Int32(cost) + first)
    }

    /// REQ-SRCH-3: the last two letters of the path, typed in the other order.
    ///
    /// - Parameters:
    ///   - step: The column's letter, not the query's last.
    ///   - count: How many of the query's code points.
    /// - Returns: Where the edit starts, and its cost.
    private func swap(_ step: Step, count: Int) -> Origin {
        let last = step.depth - 1
        guard count > 1, last > 0, query[count - 1] == path[last - 1],
            query[count - 1 - 1] == step.letter
        else {
            return .nowhere
        }
        return Origin(
            place: place(last - 1, count - 1 - 1),
            cost: Int32(KitConstants.cheapEditCost) + firstLetter(isAt: last))
    }

    /// D-507: one of the last three letters of the path, typed two places from where it belongs:
    /// *lechitin* for *lecithin*.
    ///
    /// - Parameters:
    ///   - step: The column's letter.
    ///   - count: How many of the query's code points.
    /// - Returns: Where the edit starts, and its cost.
    private func move(_ step: Step, count: Int) -> Origin {
        let start = count - Self.turned
        let depth = step.depth - Self.turned
        guard start >= 0, depth >= 0 else {
            return .nowhere
        }
        let typed = (query[start], query[start + 1], query[start + 1 + 1])
        let meant = (path[depth], path[depth + 1], step.letter)
        guard typed == (meant.2, meant.0, meant.1) || typed == (meant.1, meant.2, meant.0) else {
            return .nowhere
        }
        return Origin(
            place: place(depth, start),
            cost: Int32(KitConstants.movedLetterCost) + firstLetter(isAt: depth + 1))
    }

    /// What the path's first letter adds to an edit of several letters that has it (P-SRCH-4).
    ///
    /// - Parameter place: Which of the path's letters the edit's first is, from 1.
    /// - Returns: The cost, or 0 when it is another letter or the query's.
    private func firstLetter(isAt place: Int) -> Int32 {
        place == 1 && path[0] != query[0] ? Int32(KitConstants.firstLetterCost) : 0
    }
}
