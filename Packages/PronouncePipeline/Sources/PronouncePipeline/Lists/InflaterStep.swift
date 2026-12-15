import Compression

/// What one step of Apple's inflater did: how many input bytes it used, how many it wrote, and
/// its status.
internal struct InflaterStep {
    /// How many input bytes it used.
    internal let used: Int

    /// How many inflated bytes it wrote.
    internal let written: Int

    /// The inflater's status after the step.
    internal let status: compression_status

    /// Runs one step of the inflater.
    ///
    /// - Parameters:
    ///   - stream: The inflater.
    ///   - input: The compressed bytes at hand.
    ///   - output: Where inflated bytes go.
    ///   - flags: The inflater's flags.
    /// - Returns: How many input bytes it used, how many it wrote, and its status.
    internal static func run(
        _ stream: UnsafeMutablePointer<compression_stream>,
        input: [UInt8],
        output: inout [UInt8],
        flags: Int32
    ) -> Self {
        let outputCount = output.count
        // An empty array has no address, and the inflater needs one even to read nothing.
        let inputCount = input.count
        let buffer = input.isEmpty ? [UInt8(0)] : input
        return buffer.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { target in
                guard let sourceStart = source.baseAddress, let targetStart = target.baseAddress
                else {
                    return Self(used: 0, written: 0, status: COMPRESSION_STATUS_ERROR)
                }
                stream.pointee.src_ptr = sourceStart
                stream.pointee.src_size = inputCount
                stream.pointee.dst_ptr = targetStart
                stream.pointee.dst_size = outputCount
                let result = compression_stream_process(stream, flags)
                return Self(
                    used: inputCount - stream.pointee.src_size,
                    written: outputCount - stream.pointee.dst_size,
                    status: result
                )
            }
        }
    }
}
