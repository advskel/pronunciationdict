/// One search for the keys whose beginning is within a few edits of a query: a depth-first walk
/// of the sorted keys as a trie, with one column of edit costs for each code point of the path
/// (REQ-SRCH-2, REQ-SRCH-3, D-236).
///
/// For suggestions a key costs its cheapest beginning that uses the whole query; for typo
/// correction on submit only the whole key counts (REQ-SRCH-4). A branch stops when no cell can
/// make any key in it cheaper. Where every edit is used up, only the letters that go on with the
/// query are looked up, which leaves out almost all of the list (M35).
internal struct TypoWalk {
    /// Keys that share a path, and what the path says of them.
    private struct Node {
        /// The keys, which share their first `byteOffset` bytes; not empty.
        var keys: Range<Int>

        /// The length of the path in bytes.
        let byteOffset: Int

        /// The length of the path in code points, whose column is the last one.
        let depth: Int

        /// The cheapest cost of a beginning on the path, the first letter's included; for whole
        /// keys, the cost of the whole query into exactly the path.
        let best: Int32

        /// Whether the path's column has an edit left.
        let hasEditsLeft: Bool
    }

    /// How many steps, each branch visited and each key considered, pass between checks for a
    /// cancelled task (REQ-SRCH-5).
    internal static let cancellationInterval = 1_024

    /// The first byte of a code point that is not ASCII, and the first value of one.
    private static let beyondASCII: UInt8 = 0x80

    /// The list, for the code points of several bytes.
    private let list: SearchKeyList

    /// The bytes of its keys.
    private let bytes: KeyBytes

    /// The costs.
    private let columns: TypoColumns

    /// Room for the letters that lead on from each depth of the path.
    private let letters: UnsafeMutableBufferPointer<UInt32>

    /// Whether a key counts only as a whole (REQ-SRCH-4), not by its cheapest beginning.
    private let wholeKeys: Bool

    /// The best matches so far.
    private var picks: MatchPicks

    /// The highest cost that can still be among the picks.
    private var worst: Int32

    /// The steps taken, for the checks for cancellation.
    private var steps = 0

    /// Whether the task was found cancelled.
    private var isCancelled = false

    /// Prepares a walk.
    ///
    /// - Parameters:
    ///   - bytes: The bytes of the picks' list.
    ///   - columns: The costs of the query against the empty path.
    ///   - letters: Room for the letters that lead on from each depth.
    ///   - picks: Where the matches go.
    ///   - wholeKeys: Whether a key counts only as a whole (REQ-SRCH-4).
    private init(
        bytes: KeyBytes,
        columns: TypoColumns,
        letters: UnsafeMutableBufferPointer<UInt32>,
        picks: MatchPicks,
        wholeKeys: Bool
    ) {
        list = picks.list
        self.bytes = bytes
        self.columns = columns
        self.letters = letters
        self.picks = picks
        self.wholeKeys = wholeKeys
        worst = Self.worst(of: picks)
    }

    /// Walks a whole list and gives the best matches.
    ///
    /// - Parameters:
    ///   - query: The query's search key, as code points.
    ///   - edits: The most edits allowed (P-SRCH-3), at least one.
    ///   - picks: Where the matches go, with the list they come from.
    ///   - wholeKeys: Whether a key counts only as a whole (REQ-SRCH-4).
    /// - Returns: The matches, best first; none when the task was cancelled.
    internal static func matches(
        of query: [UInt32], edits: Int, picks: MatchPicks, wholeKeys: Bool
    ) -> [KeyMatch] {
        guard !query.isEmpty, !picks.list.isEmpty else {
            return []
        }
        let costs = TypoColumns(query: query, edits: edits)
        defer { costs.deallocate() }
        let room = UnsafeMutableBufferPointer<UInt32>.allocate(
            capacity: costs.path.count * TypoColumns.mostNextLetters(edits: edits))
        room.initialize(repeating: 0)
        defer { room.deallocate() }
        return picks.list.withKeyBytes { bytes in
            var walk = Self(
                bytes: bytes,
                columns: costs,
                letters: room,
                picks: picks,
                wholeKeys: wholeKeys
            )
            walk.visit(
                Node(
                    keys: 0..<picks.list.count,
                    byteOffset: 0,
                    depth: 0,
                    best: TypoColumns.unreachable,
                    hasEditsLeft: true
                ))
            return walk.isCancelled ? [] : walk.picks.matches
        }
    }

    /// The highest cost that some picks still take.
    ///
    /// - Parameter picks: The picks.
    /// - Returns: The cost of the worst of them when they are full, else no limit.
    private static func worst(of picks: MatchPicks) -> Int32 {
        picks.worstCost.map(Int32.init) ?? .max
    }

    /// Visits the keys that share the path.
    ///
    /// - Parameter node: The keys.
    private mutating func visit(_ node: Node) {
        var node = node
        let first = node.keys.lowerBound
        if bytes.count(at: first) == node.byteOffset {
            consider(first..<first + 1, cost: node.best)
            node.keys = first + 1..<node.keys.upperBound
        }
        guard !node.keys.isEmpty else {
            return
        }
        if node.hasEditsLeft {
            visitEveryLetter(of: node)
        } else if !checkCancelled() {
            visitNextLetters(of: node)
        }
    }

    /// Goes down every letter that follows a path, the query's own first, so that good matches
    /// are held early and the rest is cut short.
    ///
    /// - Parameter node: The keys that share the path, all of them longer.
    private mutating func visitEveryLetter(of node: Node) {
        let query = columns.query
        let next = node.depth < query.count ? query[node.depth] : 0
        if next > 0, next < Self.beyondASCII {
            visit(node, letter: next)
        }
        var keys = node.keys
        while !keys.isEmpty, !checkCancelled() {
            let start = keys.lowerBound
            let lead = bytes.byte(at: start, offset: node.byteOffset)
            let point =
                lead < Self.beyondASCII
                ? (value: UInt32(lead), length: 1)
                : list.codePoint(at: start, offset: node.byteOffset)
            let end = bytes.groupEnd(in: keys, offset: node.byteOffset, length: point.length)
            if point.value != next || next >= Self.beyondASCII {
                descend(start..<end, from: node, letter: point.value, length: point.length)
            }
            keys = end..<keys.upperBound
        }
    }

    /// Goes down only the letters that lead on to a match, where every edit is used up.
    ///
    /// - Parameter node: The keys that share the path, all of them longer.
    private mutating func visitNextLetters(of node: Node) {
        if !wholeKeys, node.best <= worst {
            // Every key here has what the path has already; one that goes on may get it cheaper.
            consider(node.keys, cost: node.best)
        }
        let useful = wholeKeys ? TypoColumns.unreachable : node.best
        let room = TypoColumns.mostNextLetters(edits: columns.edits)
        let own = UnsafeMutableBufferPointer(
            rebasing: letters[node.depth * room..<(node.depth + 1) * room])
        let count = columns.nextLetters(after: node.depth, limit: min(worst, useful - 1), into: own)
        for place in 0..<count {
            visit(node, letter: own[place])
        }
    }

    /// Goes down one letter, if keys have it after the path.
    ///
    /// - Parameters:
    ///   - node: The keys that share the path, all of them longer.
    ///   - letter: The letter's code point.
    private mutating func visit(_ node: Node, letter: UInt32) {
        let offset = node.byteOffset
        let isWide = letter >= Self.beyondASCII
        let lead = isWide ? Self.beyondASCII : UInt8(letter)
        var start = bytes.firstIndex(in: node.keys, offset: offset, from: lead)
        // The few letters of several bytes are read one after another.
        while start < node.keys.upperBound {
            let keys = start..<node.keys.upperBound
            let point =
                isWide
                ? list.codePoint(at: start, offset: offset)
                : (value: UInt32(bytes.byte(at: start, offset: offset)), length: 1)
            guard point.value != letter else {
                let end = bytes.groupEnd(in: keys, offset: offset, length: point.length)
                descend(start..<end, from: node, letter: letter, length: point.length)
                return
            }
            guard isWide else {
                return
            }
            start = bytes.groupEnd(in: keys, offset: offset, length: point.length)
        }
    }

    /// Fills the column of a path with one more letter, and visits its keys, gives them to the
    /// picks, or leaves them, as the costs say.
    ///
    /// - Parameters:
    ///   - keys: The keys that share the longer path.
    ///   - node: The node of the path before.
    ///   - letter: The letter's code point.
    ///   - length: Its length in bytes.
    private mutating func descend(
        _ keys: Range<Int>, from node: Node, letter: UInt32, length: Int
    ) {
        let column = columns.fill(node.depth + 1, letter: letter)
        let best = wholeKeys ? column.whole : min(node.best, column.whole)
        // An edit of several letters reaches back past this column, so its beginning bounds
        // deeper costs too.
        let reachable = min(column.lowest, columns.begunCost(node.depth, letter: letter))
        guard min(best, reachable) <= worst else {
            // Nothing here can rank among the picks.
            return
        }
        // REQ-SRCH-4: a whole key counts where it ends, at the cost of the whole query.
        let goesOn =
            wholeKeys ? min(best, reachable) < TypoColumns.unreachable : reachable < best
        guard goesOn else {
            consider(keys, cost: best)
            return
        }
        columns.path[node.depth] = letter
        visit(
            Node(
                keys: keys,
                byteOffset: node.byteOffset + length,
                depth: node.depth + 1,
                best: best,
                hasEditsLeft: column.hasEditsLeft
            ))
    }

    /// Gives a run of keys to the picks at a cost, unless it is unreachable or the keys start
    /// with the query, which the true prefixes already gave.
    ///
    /// - Parameters:
    ///   - range: The keys.
    ///   - cost: Their cost.
    private mutating func consider(_ range: Range<Int>, cost: Int32) {
        guard cost > 0, cost < TypoColumns.unreachable else {
            return
        }
        for index in range {
            if checkCancelled() {
                return
            }
            picks.consider(index, cost: Int(cost))
        }
        worst = Self.worst(of: picks)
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
