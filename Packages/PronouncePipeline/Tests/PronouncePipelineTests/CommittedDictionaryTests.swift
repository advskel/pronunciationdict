import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests that tie the committed dictionary, `App/Resources/dictionary.sqlite`, to the inputs it
/// is built from, and the data version to those inputs and to the dictionary itself (REQ-DEV-8,
/// D-212, D-228, D-282).
///
/// The gate has no time for a full build, so these are the cheap checks that a change to the
/// manifest, the override list, the drop list, or the list of Chinese names was followed by one.
internal struct CommittedDictionaryTests {
    /// The repository's folder, found from this file's place in it.
    private static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// The committed dictionary.
    private static let dictionary = repository.appendingPathComponent(
        PipelineConstants.dictionaryPath)

    /// The inputs that are pinned in git and whose change moves the data version: the manifest,
    /// with every source's version and hashes (D-97), the override list (D-183), and the drop
    /// list (D-188), the list of Chinese names (D-485), and the main sounds (D-541, REQ-SRC-1).
    private static let pinnedInputs = [
        PipelineConstants.manifestPath, PipelineConstants.overridesPath,
        PipelineConstants.dropListPath, PipelineConstants.chineseListPath,
        PipelineConstants.mainSoundsPath,
    ]

    /// What to do when a check of the committed dictionary fails.
    private static let remedy =
        "rebuild it with `pronounce-pipeline build` and commit it (D-122, D-228)"

    /// A data version as something to compare: the date, then the revision, where no revision
    /// is the first (D-212).
    ///
    /// - Parameter manifest: A manifest.
    /// - Returns: The date and the revision.
    private static func version(of manifest: Manifest) -> (date: String, revision: Int) {
        (manifest.date, manifest.revision ?? 1)
    }

    /// Whether an entry has the pronunciation a drop-list row names, in any form of its sound.
    ///
    /// - Parameters:
    ///   - entry: An entry of the dictionary.
    ///   - row: A row of the drop list.
    /// - Returns: True when the entry still has it.
    /// - Throws: `IPAError` when the row's American pronunciation is not valid.
    private static func has(_ entry: Entry, _ row: DropRow) throws -> Bool {
        guard row.language.isAmericanEnglish else {
            return entry.pronunciations.contains { pronunciation in
                pronunciation.language == row.language
                    && ExactText(pronunciation.ipa) == ExactText(row.ipa)
            }
        }
        let dropped = try AmericanIPA(row.ipa)
        return entry.pronunciations.contains { $0.americanIPA?.isSameSound(as: dropped) == true }
    }

    /// Whether the committed dictionary differs from the one the last commit holds (D-282).
    ///
    /// - Returns: True when it differs; false when it is the same or there is no last commit to
    ///   compare with (the other test of D-212 reports that).
    private static func dictionaryChanged() -> Bool {
        guard
            case .file(let committed) = LastCommit.file(
                PipelineConstants.dictionaryPath, in: repository)
        else {
            return false
        }
        return committedHash(of: committed) != FileHash.sha256(of: dictionary)
    }

    /// The SHA-256 of a committed file: the one its Git LFS pointer names, or its own when git
    /// holds the file itself.
    ///
    /// - Parameter committed: What git holds for the file.
    /// - Returns: The SHA-256, in lowercase hexadecimal.
    private static func committedHash(of committed: Data) -> String? {
        let prefix = "oid sha256:"
        if let text = String(bytes: committed, encoding: .utf8),
            text.hasPrefix("version https://git-lfs"),
            let line = text.split(separator: "\n").first(where: { $0.hasPrefix(prefix) })
        {
            return String(line.dropFirst(prefix.count))
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            "committed-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: url) }
        guard (try? committed.write(to: url)) != nil else {
            return nil
        }
        return FileHash.sha256(of: url)
    }

    @Test
    internal func `D-228 the committed dictionary has the manifest's data version and sources`()
        async throws
    {
        let manifest = try Manifest.read(root: Self.repository)
        let reader = try DictionaryReader(url: Self.dictionary)
        #expect(
            reader.facts.dataVersion == manifest.dataVersion,
            """
            App/Resources/dictionary.sqlite has the data version \(reader.facts.dataVersion) and \
            data/sources.json \(manifest.dataVersion): \(Self.remedy)
            """)
        // REQ-OUT-4: the source table is the manifest's, so a changed pin or credit shows too.
        #expect(
            try await reader.sources() == SourceRows.rows(of: manifest),
            "the dictionary's source table is not data/sources.json's: \(Self.remedy)")
    }

    @Test
    internal func `D-228 each override line is first in the committed dictionary's entry`()
        async throws
    {
        let reader = try DictionaryReader(url: Self.dictionary)
        let records = try OverrideImporter.records(root: Self.repository)
        #expect(!records.isEmpty)
        for record in records {
            let entries = try await reader.entries(forKey: SpellingKeys.searchKey(record.spelling))
            let entry = entries.first { entry in
                entry.kind == record.kind && entry.context == record.context
                    && ExactText(entry.spelling) == ExactText(record.spelling)
            }
            let line = record.pronunciations.map { "\($0.language.code) \($0.ipa)" }
            let first = entry?.pronunciations.prefix(line.count) ?? []
            let isFirst =
                Set(first.map { "\($0.language.code) \($0.ipa)" }) == Set(line)
                && first.allSatisfy { $0.sources.first == .override }
            #expect(
                isFirst,
                """
                the override line of \(record.spelling) (\(record.kind.code)) is not first in \
                the dictionary's entry: \(Self.remedy)
                """)
        }
    }

    @Test
    internal func `D-228 no drop-list pronunciation is in the committed dictionary`() async throws {
        let reader = try DictionaryReader(url: Self.dictionary)
        let rows = try DropList.read(root: Self.repository).rows
        #expect(!rows.isEmpty)
        for row in rows {
            let mergeKey = SpellingKeys.mergeKey(row.spelling)
            let entries = try await reader.entries(forKey: SpellingKeys.searchKey(row.spelling))
                .filter { entry in
                    entry.kind == row.kind && entry.context == row.context
                        && SpellingKeys.mergeKey(entry.spelling) == mergeKey
                }
            // Where a spelling in capitals only or with accents stands apart, the row names its
            // own (D-189, D-227); otherwise every entry of the key is looked at.
            let named = entries.filter { row.names($0.spelling) }
            for entry in named.isEmpty ? entries : named {
                #expect(
                    try !Self.has(entry, row),
                    """
                    \(row.ipa), which data/drops.tsv removes from \(row.spelling), is in the \
                    dictionary: \(Self.remedy)
                    """)
            }
        }
    }

    @Test
    internal func `D-212 the data version moved when a pinned input changed since the last commit`()
        throws
    {
        let manifest = try Manifest.read(root: Self.repository)
        let committed = LastCommit.file(PipelineConstants.manifestPath, in: Self.repository)
        guard case .file(let data) = committed else {
            // A repository's first commit has nothing to compare with; no git at all is a gate
            // that cannot check, and fails.
            #expect(
                committed == .absent,
                "git cannot read the last commit, which this check compares the manifest with")
            return
        }
        let last = try Manifest.read(data)
        var changed = Self.pinnedInputs.filter { path in
            let working = FileManager.default.contents(
                atPath: Self.repository.appendingPathComponent(path).path)
            return LastCommit.file(path, in: Self.repository)
                != working.map(LastCommit.Answer.file) ?? .absent
        }
        // D-282: a rebuilt dictionary moves the data version too, so that no two dictionaries
        // carry one version.
        if Self.dictionaryChanged() {
            changed.append(PipelineConstants.dictionaryPath)
        }
        #expect(
            changed.isEmpty || Self.version(of: manifest) > Self.version(of: last),
            """
            \(changed.joined(separator: ", ")) changed since the last commit, and the data \
            version is still \(last.dataVersion): set a later `date` in data/sources.json, or \
            the next `revision` for a change on the same day (D-97, D-183, D-188, D-212, D-282)
            """)
    }

    @Test
    internal func `D-485 every row of the list of Chinese names names an entry of the dictionary`()
        async throws
    {
        let text = try String(
            contentsOf: Self.repository.appendingPathComponent(PipelineConstants.chineseListPath),
            encoding: .utf8)
        let rows = text.split(separator: "\n").dropFirst().map { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        }
        #expect(!rows.isEmpty)
        let reader = try DictionaryReader(url: Self.dictionary)
        var found: Set<[String]> = []
        for row in rows {
            let entries = try await reader.entries(forKey: SpellingKeys.searchKey(row[0]))
            // The merge reads the list before it takes the tone marks off a name (D-512).
            let isListed = entries.contains { entry in
                [entry.kind.code, entry.context] == Array(row[1...2])
                    && [row[0], SpellingKeys.withoutTones(row[0])].map(ExactText.init)
                        .contains(ExactText(entry.spelling))
            }
            if isListed {
                found.insert(row)
            }
        }
        let missing = rows.first { !found.contains($0) }
        #expect(
            missing == nil,
            """
            the row \(missing ?? []) of data/pinyin.tsv names no entry of the committed dictionary \
            by its spelling, kind, and context: \(Self.remedy)
            """)
    }

    @Test
    internal func `D-541 the committed dictionary has the main sounds of each row first`()
        async throws
    {
        let text = try String(
            contentsOf: Self.repository.appendingPathComponent(PipelineConstants.mainSoundsPath),
            encoding: .utf8)
        let rows = text.split(separator: "\n").dropFirst().map { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        }
        #expect(!rows.isEmpty)
        let reader = try DictionaryReader(url: Self.dictionary)
        for row in rows {
            let sounds = row[2].components(separatedBy: PipelineConstants.mainSoundsSeparator)
            let entries = try await reader.entries(forKey: SpellingKeys.searchKey(row[0]))
            let isThere = entries.contains { entry in
                entry.pronunciations.prefix(sounds.count).map(\.ipa) == sounds
                    && entry.pronunciations.filter { $0.label == .common }.map(\.ipa) == sounds
            }
            #expect(isThere, "\(row[0]) of data/main-sounds.tsv: \(Self.remedy)")
        }
    }

    @Test
    internal func `D-282 a committed dictionary is known by the SHA-256 of its Git LFS pointer`() {
        let pointer = Data(
            """
            version https://git-lfs.github.com/spec/v1
            oid sha256:3cfea8c6eaf14f8d5dcc5f2cbf6f73448bd4c67e9edfeae480b4fc3ca5e309f3
            size 86712320

            """.utf8)
        #expect(
            Self.committedHash(of: pointer)
                == "3cfea8c6eaf14f8d5dcc5f2cbf6f73448bd4c67e9edfeae480b4fc3ca5e309f3")
        // A file stored without Git LFS is hashed as it is.
        #expect(
            Self.committedHash(of: Data("abc".utf8))
                == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }
}
