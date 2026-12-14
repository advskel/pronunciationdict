/// One member of a zip file, as its central directory describes it.
internal struct ZipEntry {
    /// How it is compressed: 0 stored, 8 deflate.
    internal let method: UInt16

    /// Its size in the archive.
    internal let packedSize: Int

    /// Its size once read.
    internal let size: Int

    /// Where its local header starts.
    internal let localHeader: Int
}
