/// Every search key with its popularity and display text, packed for the matcher (REQ-SRCH-1).
///
/// The keys are held in UTF-8 byte order, which is code-point order and the order of the
/// dictionary's `search_key` table, in one byte buffer with offsets, so that the whole list of
/// the full dictionary stays well within P-DEV-6. A display text is held only where it differs
/// from its key.
public struct SearchKeyList: Sendable {
    /// The bytes of every key, one after another.
    private var keyBytes: [UInt8] = []

    /// Where each key starts in `keyBytes`, and one more offset where the last ends.
    private var keyStarts: [UInt32] = [0]

    /// Each key's popularity (P-SRCH-7).
    private var popularities: [UInt8] = []

    /// The bytes of every display text that differs from its key, one after another.
    private var displayBytes: [UInt8] = []

    /// Where each key's display text starts in `displayBytes`, and one more offset where the
    /// last ends; an empty range means the key is its own display text.
    private var displayStarts: [UInt32] = [0]

    /// The number of keys.
    public var count: Int {
        popularities.count
    }

    /// Whether the list has no key.
    public var isEmpty: Bool {
        popularities.isEmpty
    }

    /// The memory the list's storage takes, in bytes (P-DEV-6, REQ-UI-24).
    public var byteCount: Int {
        keyBytes.capacity + popularities.capacity + displayBytes.capacity
            + (keyStarts.capacity + displayStarts.capacity) * MemoryLayout<UInt32>.stride
    }

    /// Makes an empty list with room for its keys, taken once: a list that grows is copied again
    /// and again, and holds up to a third more than it needs (P-DEV-6).
    ///
    /// - Parameter size: How much the list will hold; one that is too small only grows.
    public init(reserving size: KeyListSize = KeyListSize()) {
        keyBytes.reserveCapacity(size.keyBytes)
        keyStarts.reserveCapacity(size.count + 1)
        popularities.reserveCapacity(size.count)
        displayBytes.reserveCapacity(size.displayBytes)
        displayStarts.reserveCapacity(size.count + 1)
    }

    /// Adds a key after the last one.
    ///
    /// - Parameters:
    ///   - key: The search key (REQ-KEY-1); it must come after the last key in code-point order.
    ///   - popularity: Its popularity, from 1 to 255 (P-SRCH-7); a value outside is clamped.
    ///   - display: The text a suggestion shows for it (REQ-IDX-4).
    /// - Throws: `SearchKeyListError` for an empty key or one out of order.
    public mutating func append(key: String, popularity: Int, display: String)
        throws(SearchKeyListError)
    {
        let bytes = Array(key.utf8)
        guard !bytes.isEmpty else {
            throw .emptyKey
        }
        if !isEmpty, !keyBytes(at: count - 1).lexicographicallyPrecedes(bytes) {
            throw .outOfOrder(key)
        }
        keyBytes.append(contentsOf: bytes)
        keyStarts.append(UInt32(keyBytes.count))
        popularities.append(UInt8(clamping: popularity))
        if display != key {
            displayBytes.append(contentsOf: display.utf8)
        }
        displayStarts.append(UInt32(displayBytes.count))
    }

    /// The key at a place in the list.
    ///
    /// - Parameter index: The place.
    /// - Returns: The key.
    public func key(at index: Int) -> String {
        // A key was appended as a string, so its bytes are valid UTF-8.
        String(validating: keyBytes(at: index), as: UTF8.self) ?? ""
    }

    /// The text a suggestion shows for the key at a place in the list (REQ-IDX-4).
    ///
    /// - Parameter index: The place.
    /// - Returns: The display text.
    public func display(at index: Int) -> String {
        let start = Int(displayStarts[index])
        let end = Int(displayStarts[index + 1])
        guard start < end else {
            return key(at: index)
        }
        return String(validating: displayBytes[start..<end], as: UTF8.self) ?? ""
    }

    /// The popularity of the key at a place in the list (P-SRCH-7).
    ///
    /// - Parameter index: The place.
    /// - Returns: The popularity.
    public func popularity(at index: Int) -> Int {
        Int(popularities[index])
    }

    /// The bytes of the key at a place in the list.
    ///
    /// - Parameter index: The place.
    /// - Returns: The key's UTF-8 bytes.
    internal func keyBytes(at index: Int) -> ArraySlice<UInt8> {
        keyBytes[Int(keyStarts[index])..<Int(keyStarts[index + 1])]
    }

    /// Gives the bytes of every key to a search, without a copy.
    ///
    /// - Parameter body: The search.
    /// - Returns: What the search returns.
    internal func withKeyBytes<Result>(_ body: (KeyBytes) -> Result) -> Result {
        keyBytes.withUnsafeBufferPointer { bytes in
            keyStarts.withUnsafeBufferPointer { starts in
                body(KeyBytes(bytes: bytes, starts: starts))
            }
        }
    }

    /// The number of code points in the key at a place in the list, its length for ranking
    /// (REQ-SRCH-2).
    ///
    /// - Parameter index: The place.
    /// - Returns: The length.
    internal func keyLength(at index: Int) -> Int {
        keyBytes(at: index).count { !UTF8.isContinuation($0) }
    }
}
