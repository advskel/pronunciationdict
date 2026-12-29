/// The bytes of a key list's keys, read without a copy or a check while a search looks through
/// them (REQ-SRCH-1, P-DEV-3).
///
/// It is valid only inside `SearchKeyList.withKeyBytes(_:)`.
internal struct KeyBytes {
    /// The bytes of every key, one after another.
    private let bytes: UnsafeBufferPointer<UInt8>

    /// Where each key starts, and one more offset where the last ends.
    private let starts: UnsafeBufferPointer<UInt32>

    /// Makes the view.
    ///
    /// - Parameters:
    ///   - bytes: The bytes of every key.
    ///   - starts: Where each key starts, and where the last ends.
    internal init(bytes: UnsafeBufferPointer<UInt8>, starts: UnsafeBufferPointer<UInt32>) {
        self.bytes = bytes
        self.starts = starts
    }

    /// The length in bytes of the key at a place.
    ///
    /// - Parameter index: The place.
    /// - Returns: The length.
    internal func count(at index: Int) -> Int {
        Int(starts[index + 1] &- starts[index])
    }

    /// One byte of the key at a place.
    ///
    /// - Parameters:
    ///   - index: The place.
    ///   - offset: The byte's offset, inside the key.
    /// - Returns: The byte.
    internal func byte(at index: Int, offset: Int) -> UInt8 {
        bytes[Int(starts[index]) + offset]
    }

    /// The first key of a run that has a byte or a higher one at an offset.
    ///
    /// - Parameters:
    ///   - range: The run, keys that share what comes before the offset and are longer.
    ///   - offset: The offset.
    ///   - lead: The byte.
    /// - Returns: Its place, or the run's end.
    internal func firstIndex(in range: Range<Int>, offset: Int, from lead: UInt8) -> Int {
        var low = range.lowerBound
        var high = range.upperBound
        while low < high {
            let middle = (low + high) >> 1
            if byte(at: middle, offset: offset) < lead {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return low
    }

    /// The end of the keys at the beginning of a run that have the first one's byte at an offset,
    /// found by steps that double, since most such groups are small.
    ///
    /// - Parameters:
    ///   - range: The run, not empty, as `firstIndex(in:offset:from:)` takes it.
    ///   - offset: The offset.
    /// - Returns: The end.
    internal func groupEnd(in range: Range<Int>, offset: Int) -> Int {
        let lead = byte(at: range.lowerBound, offset: offset)
        var low = range.lowerBound + 1
        var high = low
        var step = 1
        while high < range.upperBound, byte(at: high, offset: offset) == lead {
            low = high + 1
            high = low + step
            step += step
        }
        high = min(high, range.upperBound)
        while low < high {
            let middle = (low + high) >> 1
            if byte(at: middle, offset: offset) == lead {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return low
    }

    /// The same for a code point of several bytes, which the first of the run has at an offset.
    ///
    /// - Parameters:
    ///   - range: The run, not empty.
    ///   - offset: The offset.
    ///   - length: The code point's length in bytes.
    /// - Returns: The end.
    internal func groupEnd(in range: Range<Int>, offset: Int, length: Int) -> Int {
        var end = range.upperBound
        for place in offset..<offset + length {
            end = groupEnd(in: range.lowerBound..<end, offset: place)
        }
        return end
    }
}
