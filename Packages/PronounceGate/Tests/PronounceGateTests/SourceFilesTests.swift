import Testing

@testable import PronounceGate

/// Tests of how the gate's tools find Swift files.
internal struct SourceFilesTests {
    @Test
    internal func `REQ-DEV-4 every Swift file under a folder is found, but no build output`() throws
    {
        let folder = try TemporaryFolder()
        defer { folder.remove() }
        try folder.write("", to: "B.swift")
        try folder.write("", to: "Sources/Deep/A.swift")
        try folder.write("", to: "Notes.txt")
        try folder.write("", to: ".build/checkouts/Other/C.swift")
        try folder.write("", to: "Sub/.swiftpm/D.swift")
        try folder.write("", to: "DerivedData/E.swift")
        let single = try folder.write("", to: "Elsewhere/F.txt")

        let files = try SourceFiles.swiftFiles(under: [
            folder.path + "/Sources", folder.path, single,
        ])

        let expected = [
            "B.swift", "Elsewhere/F.txt", "Sources/Deep/A.swift", "Sources/Deep/A.swift",
        ]
        #expect(files == expected.map { "\(folder.path)/\($0)" }.sorted())
    }

    @Test
    internal func `REQ-DEV-4 a path that does not exist is an error`() throws {
        let folder = try TemporaryFolder()
        defer { folder.remove() }
        let missing = folder.path + "/Missing"

        #expect(throws: GateError.missingPath(missing)) {
            try SourceFiles.swiftFiles(under: [folder.path, missing])
        }
    }
}
