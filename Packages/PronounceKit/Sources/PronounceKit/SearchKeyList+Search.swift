/// The searches the matcher makes in a key list.
extension SearchKeyList {
    /// The first place in a run of the list where a condition holds, for a condition that holds
    /// from some place to the end of the run.
    ///
    /// - Parameters:
    ///   - range: The run.
    ///   - condition: False before some place in the run and true from it on.
    /// - Returns: That place, or the run's end when it never holds.
    internal func firstIndex(in range: Range<Int>, where condition: (Int) -> Bool) -> Int {
        var low = range.lowerBound
        var high = range.upperBound
        while low < high {
            let middle = low + (high - low) >> 1
            if condition(middle) {
                high = middle
            } else {
                low = middle + 1
            }
        }
        return low
    }

    /// The code point that starts at a byte offset of the key at a place, with its length in
    /// bytes.
    ///
    /// - Parameters:
    ///   - index: The key's place.
    ///   - offset: The byte offset, which starts a code point and is inside the key.
    /// - Returns: The code point's value and its UTF-8 length.
    internal func codePoint(at index: Int, offset: Int) -> (value: UInt32, length: Int) {
        let bytes = keyBytes(at: index).dropFirst(offset)
        var iterator = bytes.makeIterator()
        var decoder = UTF8()
        guard case .scalarValue(let scalar) = decoder.decode(&iterator) else {
            // A key is valid UTF-8; a broken byte stands for itself.
            return (UInt32(bytes.first ?? 0), 1)
        }
        return (scalar.value, UTF8.width(scalar))
    }
}
