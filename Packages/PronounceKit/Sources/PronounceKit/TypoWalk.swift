/// One search for the keys whose beginning is within a few edits of a query: a depth-first walk
/// of the sorted keys as a trie, with one column of edit costs for each code point of the path
/// (REQ-SRCH-2, REQ-SRCH-3, D-236).
///
/// Each cell of a column holds, for a number of the query's code points and for each number of
/// edits up to the limit, the cheapest cost in half-points of turning them into the path. The
/// limit counts edits and the costs only rank (P-SRCH-3), so a cell keeps a cost for each count.
/// For suggestions a key costs its cheapest beginning that uses the whole query; for typo
/// correction on submit only the whole key counts (REQ-SRCH-4). A branch stops when no cell can
/// make any key in it cheaper.
internal struct TypoWalk {
    /// How many steps, each branch visited and each key considered, pass between checks for a
    /// cancelled task (REQ-SRCH-5).
    internal static let cancellationInterval = 1_024

    /// A cost too high for any match, low enough that adding a few costs to it cannot overflow.
    private static let unreachable = Int(Int32.max)

    /// The value of the letter a, the first with neighbors on the keyboard.
    private static let letterA = UInt32(("a" as Unicode.Scalar).value)

    /// The letters a to z, as bits of a mask.
    private static let letterCount = 26

    /// For each letter from a to z, its neighbors on the keyboard as bits (P-SRCH-9).
    private static let neighborMasks: [UInt32] = (0..<letterCount).map { offset in
        let letter = Character(Unicode.Scalar(letterA + UInt32(offset)) ?? " ")
        let neighbors = (KitConstants.keyboardNeighbors[letter] ?? "").unicodeScalars
        return neighbors.reduce(0) { mask, neighbor in mask | (1 << (neighbor.value - letterA)) }
    }

    /// The keys.
    private let list: SearchKeyList

    /// The query's search key, as code points.
    private let query: [UInt32]

    /// The most edits allowed (P-SRCH-3).
    private let edits: Int

    /// Whether a key counts only as a whole (REQ-SRCH-4), not by its cheapest beginning.
    private let wholeKeys: Bool

    /// What deleting each of the query's code points costs: less after the same letter.
    private let deletionCosts: [Int]

    /// What the path's first letter adds where it is not the query's (P-SRCH-4).
    private var firstLetterCost = 0

    /// The number of cells in a column.
    private let cellCount: Int

    /// The best matches so far.
    private var picks: MatchPicks

    /// The columns of the path, one after another, from the empty path down; only the cells
    /// within the allowed edits of the diagonal are kept current.
    private var columns: [Int] = []

    /// The cheapest cell of each column of the path.
    private var lowests: [Int] = []

    /// The code points of the path.
    private var path: [UInt32] = []

    /// The steps taken, for the checks for cancellation.
    private var steps = 0

    /// Whether the task was found cancelled.
    private var isCancelled = false

    /// Prepares a walk.
    ///
    /// - Parameters:
    ///   - list: The keys.
    ///   - query: The query's search key, as code points; not empty.
    ///   - edits: The most edits allowed.
    ///   - picks: Where the matches go.
    ///   - wholeKeys: Whether a key counts only as a whole (REQ-SRCH-4).
    internal init(
        list: SearchKeyList,
        query: [UInt32],
        edits: Int,
        picks: MatchPicks,
        wholeKeys: Bool
    ) {
        self.list = list
        self.query = query
        self.edits = edits
        self.wholeKeys = wholeKeys
        self.picks = picks
        cellCount = (query.count + 1) * (edits + 1)
        // P-SRCH-4: one of two same letters side by side deleted is cheap, the one after the
        // typed same letter, so deleting both costs 0.5 and 1.0, as inserting both does (R3-33).
        deletionCosts = query.indices.map { place in
            let doubled = place > 0 && query[place - 1] == query[place]
            return doubled ? KitConstants.cheapEditCost : KitConstants.editCost
        }
    }

    /// Whether two letters are neighbors on the keyboard (P-SRCH-9).
    ///
    /// - Parameters:
    ///   - first: A code point.
    ///   - second: Another.
    /// - Returns: True when both are letters from a to z whose keys touch.
    private static func areNeighbors(_ first: UInt32, _ second: UInt32) -> Bool {
        let offsets = (first &- letterA, second &- letterA)
        guard offsets.0 < letterCount, offsets.1 < letterCount else {
            return false
        }
        return neighborMasks[Int(offsets.0)] & (1 << offsets.1) != 0
    }

    /// Walks the whole list and gives the best matches.
    ///
    /// - Returns: The matches, best first; none when the task was cancelled.
    internal mutating func run() -> [KeyMatch] {
        guard !query.isEmpty, !list.isEmpty else {
            return []
        }
        columns = [Int](repeating: Self.unreachable, count: cellCount)
        var cost = 0
        for count in 0...min(query.count, edits) {
            columns[cell(count, count)] = cost
            if count < query.count {
                cost += deletionCosts[count]
            }
        }
        lowests = [0]
        visit(0..<list.count, byteOffset: 0, depth: 0, best: Self.unreachable)
        return isCancelled ? [] : picks.matches
    }

    /// The place in a column of the cell for some of the query's code points and some edits.
    ///
    /// - Parameters:
    ///   - count: How many of the query's code points.
    ///   - edits: How many edits.
    /// - Returns: The place.
    private func cell(_ count: Int, _ edits: Int) -> Int {
        count * (self.edits + 1) + edits
    }

    /// The cost in a cell of a column of the path, or unreachable outside the cells kept.
    ///
    /// A cell more edits from the diagonal than allowed is never reachable: only an insertion or
    /// a deletion moves off it.
    ///
    /// - Parameters:
    ///   - depth: The column's depth.
    ///   - count: How many of the query's code points.
    ///   - used: How many edits.
    /// - Returns: The cost.
    private func value(_ depth: Int, _ count: Int, _ used: Int) -> Int {
        guard count >= 0, count <= query.count, abs(count - depth) <= edits else {
            return Self.unreachable
        }
        return columns[depth * cellCount + cell(count, used)]
    }

    /// Visits the keys that share the path, whose column is the last one.
    ///
    /// - Parameters:
    ///   - range: The keys, which share their first `byteOffset` bytes.
    ///   - byteOffset: The length of the path in bytes.
    ///   - depth: The length of the path in code points.
    ///   - best: The cheapest cost of a beginning on the path, the first letter's included; for
    ///     whole keys, the cost of the whole query into exactly the path.
    private mutating func visit(_ range: Range<Int>, byteOffset: Int, depth: Int, best: Int) {
        var start = range.lowerBound
        if start < range.upperBound, list.keyByteCount(at: start) == byteOffset {
            consider(start..<start + 1, cost: best)
            start += 1
        }
        while start < range.upperBound, !checkCancelled() {
            let point = list.codePoint(at: start, offset: byteOffset)
            let end = childEnd(from: start, in: range, byteOffset: byteOffset, width: point.length)
            let (whole, lowest) = fillColumn(depth + 1, letter: point.value)
            let childBest = wholeKeys ? whole : min(best, whole)
            // A swap reaches back past this column to the one before, so that one bounds
            // deeper costs too.
            let reachable = min(lowest, lowests[depth] + KitConstants.cheapEditCost)
            if let worst = picks.worstCost, min(childBest, reachable) > worst {
                // Nothing here can rank among the picks.
            } else if wholeKeys {
                // REQ-SRCH-4: a key counts where it ends, at the cost of the whole query.
                if reachable < Self.unreachable || childBest < Self.unreachable {
                    setPath(depth, letter: point.value, lowest: lowest)
                    visit(
                        start..<end,
                        byteOffset: byteOffset + point.length,
                        depth: depth + 1,
                        best: childBest
                    )
                }
            } else if reachable < childBest {
                setPath(depth, letter: point.value, lowest: lowest)
                visit(
                    start..<end,
                    byteOffset: byteOffset + point.length,
                    depth: depth + 1,
                    best: childBest
                )
            } else {
                consider(start..<end, cost: childBest)
            }
            start = end
        }
    }

    /// Records a step of the path.
    ///
    /// - Parameters:
    ///   - depth: The step's place.
    ///   - letter: Its code point.
    ///   - lowest: The cheapest cell of its column.
    private mutating func setPath(_ depth: Int, letter: UInt32, lowest: Int) {
        if path.count > depth {
            path[depth] = letter
        } else {
            path.append(letter)
        }
        if lowests.count > depth + 1 {
            lowests[depth + 1] = lowest
        } else {
            lowests.append(lowest)
        }
    }

    /// The end of the run of keys that have the same code point after the path as the key at a
    /// place.
    ///
    /// - Parameters:
    ///   - start: The place of the run's first key.
    ///   - range: The keys that share the path.
    ///   - byteOffset: The length of the path in bytes.
    ///   - width: The code point's length in bytes.
    /// - Returns: The end of the run.
    private func childEnd(from start: Int, in range: Range<Int>, byteOffset: Int, width: Int)
        -> Int
    {
        let lead = list.keyByte(at: start, offset: byteOffset)
        return list.firstIndex(in: start + 1..<range.upperBound) { index in
            // Keys of the range are longer than the path, and one whose first byte here equals
            // the lead has the whole code point.
            if list.keyByte(at: index, offset: byteOffset) != lead {
                return true
            }
            for place in 1..<width
            where list.keyByte(at: index, offset: byteOffset + place)
                != list.keyByte(at: start, offset: byteOffset + place)
            {
                return true
            }
            return false
        }
    }

    /// Fills the column for the path with one more code point.
    ///
    /// - Parameters:
    ///   - depth: The column's depth, one more than the path's.
    ///   - letter: The code point.
    /// - Returns: The cheapest cost that uses the whole query, and the cheapest cell.
    private mutating func fillColumn(_ depth: Int, letter: UInt32) -> (whole: Int, lowest: Int) {
        let needed = (depth + 1) * cellCount
        if columns.count < needed {
            columns.append(
                contentsOf: repeatElement(Self.unreachable, count: needed - columns.count))
        }
        if depth == 1 {
            firstLetterCost = letter == query[0] ? 0 : KitConstants.firstLetterCost
        }
        let pathLast = depth > 1 ? path[depth - 1 - 1] : nil
        // P-SRCH-4: a letter inserted beside the same letter is a cheap edit.
        let insertion =
            pathLast == letter ? KitConstants.cheapEditCost : KitConstants.editCost
        let lower = max(0, depth - edits)
        let upper = min(query.count, depth + edits)
        var lowest = Self.unreachable
        var whole = Self.unreachable
        guard lower <= upper else {
            return (whole, lowest)
        }
        let base = depth * cellCount
        for count in lower...upper {
            for used in 0...edits {
                let cost = cellCost(
                    depth, count: count, used: used, letter: letter, insertion: insertion)
                columns[base + cell(count, used)] = cost
                lowest = min(lowest, cost)
                if count == query.count {
                    whole = min(whole, cost)
                }
            }
        }
        return (whole, lowest)
    }

    /// The cost of one cell of a column, from the cells before it (REQ-SRCH-3, P-SRCH-4).
    ///
    /// - Parameters:
    ///   - depth: The column's depth.
    ///   - count: How many of the query's code points.
    ///   - used: How many edits.
    ///   - letter: The column's code point.
    ///   - insertion: What inserting `letter` costs.
    /// - Returns: The cost.
    private func cellCost(_ depth: Int, count: Int, used: Int, letter: UInt32, insertion: Int)
        -> Int
    {
        let previous = depth - 1
        // P-SRCH-4: every way into the first column changes the first letter, or keeps it.
        let first = previous == 0 ? firstLetterCost : 0
        var cost = Self.unreachable
        if used > 0 {
            cost = min(cost, value(previous, count, used - 1) + insertion + first)
        }
        guard count > 0 else {
            return cost
        }
        let typed = query[count - 1]
        if used > 0 {
            cost = min(cost, value(depth, count - 1, used - 1) + deletionCosts[count - 1])
        }
        if typed == letter {
            cost = min(cost, value(previous, count - 1, used) + first)
        } else if used > 0 {
            let isSlip = Self.areNeighbors(typed, letter)
            // D-506: a slip from the first letter to a neighboring key adds nothing.
            let substitution =
                (isSlip ? KitConstants.cheapEditCost : KitConstants.editCost)
                + (isSlip && count == 1 ? 0 : first)
            cost = min(cost, value(previous, count - 1, used - 1) + substitution)
        }
        // REQ-SRCH-3: a swap of two neighboring letters.
        let beforeLast = count - 1 - 1
        if used > 0, beforeLast >= 0, previous > 0, typed == path[previous - 1],
            query[beforeLast] == letter, letter != typed
        {
            let swap = value(previous - 1, beforeLast, used - 1) + KitConstants.cheapEditCost
            cost = min(cost, swap + (previous == 1 ? firstLetterCost : 0))
        }
        return min(cost, Self.unreachable)
    }

    /// Gives a run of keys to the picks at a cost, unless it is unreachable or the keys start
    /// with the query, which the true prefixes already gave.
    ///
    /// - Parameters:
    ///   - range: The keys.
    ///   - cost: Their cost.
    private mutating func consider(_ range: Range<Int>, cost: Int) {
        guard cost > 0, cost < Self.unreachable else {
            return
        }
        for index in range {
            if checkCancelled() {
                return
            }
            picks.consider(index, cost: cost)
        }
    }

    /// Counts a step and, every `cancellationInterval` steps, reads whether the task was
    /// cancelled (REQ-SRCH-5).
    ///
    /// - Returns: True once the task is found cancelled.
    private mutating func checkCancelled() -> Bool {
        steps += 1
        if !isCancelled, steps.isMultiple(of: Self.cancellationInterval) {
            isCancelled = Task.isCancelled
        }
        return isCancelled
    }
}
