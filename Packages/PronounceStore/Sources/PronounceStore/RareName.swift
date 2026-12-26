import GRDB
import PronounceKit

/// One row of `rare_name`: a name that only the AI answers give and that few people have, in one
/// short row in place of an entry with its rows in five tables (REQ-DB-11, D-494).
///
/// A row is made only of an entry that it gives back whole, so nothing is lost by it.
internal struct RareName: Sendable, Hashable {
    /// The columns a query must select, in no order that matters.
    internal static let columns =
        "key, spelling, popularity, detail, ipa, confidence, lang, native_ipa, written, "
        + "traditional, native_sources, native_reviewed"

    /// What parts the American pronunciations in their column; no pronunciation holds it.
    private static let ipaSeparator = "|"

    /// What parts the source codes in their column.
    private static let codeSeparator = " "

    /// The table's name, for errors.
    private static let table = "rare_name"

    /// The name's search key, the only one it has.
    internal let key: String

    /// The spelling, or nil when it is the key with a capital.
    private let spelling: String?

    /// The key's popularity (P-SRCH-7).
    internal let popularity: Int

    /// The entry's detail, if any: surname, given name, or both.
    private let detail: String?

    /// The American pronunciations, joined.
    private let ipa: String

    /// Their confidence, or nil when it is that of an AI answer (P-CONF-3).
    private let confidence: Double?

    /// The native form's language, or nil without a native form.
    private let language: String?

    /// The native form's sound, if known.
    private let nativeIPA: String?

    /// The native form's spelling, if known.
    private let written: String?

    /// The same in traditional Chinese characters, where it differs.
    private let traditional: String?

    /// The codes of the native form's sources, joined, or nil for the AI answers alone.
    private let nativeSources: String?

    /// Whether a source, and not only the AI, gives the native form.
    private let isNativeReviewed: Bool

    /// The name as displayed and suggested.
    internal var display: String { spelling ?? Self.capitalized(key) }

    /// Makes the row of an entry, if the entry fits one.
    ///
    /// It does when it is a `name` with one key that the key list does not have, no other entry
    /// has the key, no full-text search finds it, and the row gives back the same entry.
    ///
    /// - Parameters:
    ///   - item: The entry with its keys, of which no other entry has one.
    ///   - row: Its key's search-key row.
    internal init?(_ item: IndexedEntry, row: SearchKeyRow) {
        let entry = item.entry
        let american = entry.pronunciations.filter(\.language.isAmericanEnglish)
        let native = entry.pronunciations.first { !$0.language.isAmericanEnglish }
        guard entry.kind == .name, item.keys == [row.key], !row.isListed,
            row.display == entry.spelling, !FullText.indexes(entry), let first = american.first
        else {
            return nil
        }
        key = row.key
        spelling = entry.spelling == Self.capitalized(row.key) ? nil : entry.spelling
        popularity = row.popularity
        detail = entry.detail
        ipa = american.map(\.ipa).joined(separator: Self.ipaSeparator)
        confidence = first.confidence == StoreConstants.rareNameConfidence ? nil : first.confidence
        language = native?.language.code
        nativeIPA = native.flatMap { $0.ipa.isEmpty ? nil : $0.ipa }
        written = native?.written?.text
        traditional = native?.written?.traditional
        nativeSources =
            native.map(\.sources) == [.generated]
            ? nil : native?.sources.map(\.rawValue).joined(separator: Self.codeSeparator)
        isNativeReviewed = native?.reviewed ?? false
        guard (try? self.entry()) == entry else {
            return nil
        }
    }

    /// Reads a row.
    ///
    /// - Parameter row: The row, with `columns`.
    /// - Throws: `DictionaryReadError.damaged` for a value of the wrong type.
    internal init(row: Row) throws(DictionaryReadError) {
        key = try row.value("key", in: Self.table)
        spelling = try row.value("spelling", in: Self.table)
        popularity = try row.value("popularity", in: Self.table)
        detail = try row.value("detail", in: Self.table)
        ipa = try row.value("ipa", in: Self.table)
        confidence = try row.value("confidence", in: Self.table)
        language = try row.value("lang", in: Self.table)
        nativeIPA = try row.value("native_ipa", in: Self.table)
        written = try row.value("written", in: Self.table)
        traditional = try row.value("traditional", in: Self.table)
        nativeSources = try row.value("native_sources", in: Self.table)
        isNativeReviewed = try row.value("native_reviewed", in: Self.table)
    }

    /// A key with its first letter as a capital, which most names are spelled as.
    ///
    /// - Parameter key: The key.
    /// - Returns: *Balgyn* for "balgyn".
    private static func capitalized(_ key: String) -> String {
        key.prefix(1).uppercased() + key.dropFirst()
    }

    /// Reads the rows a query selects, in its order.
    ///
    /// - Parameters:
    ///   - database: The connection.
    ///   - condition: What follows `FROM rare_name`, fixed text of this package.
    ///   - arguments: Its bound values (REQ-SEC-4).
    /// - Returns: The rows.
    /// - Throws: `DictionaryReadError.damaged` or an error of SQLite.
    internal static func rows(
        _ database: Database, _ condition: String, arguments: StatementArguments
    ) throws -> [Self] {
        try Row.fetchAll(
            database, sql: "SELECT \(columns) FROM rare_name \(condition)", arguments: arguments
        )
        .map { try Self(row: $0) }
    }

    /// The entry that the row stands for, built through the entry model's own checks.
    ///
    /// - Returns: The entry.
    /// - Throws: `DictionaryReadError.damaged` for a row the entry model refuses.
    internal func entry() throws(DictionaryReadError) -> Entry {
        do {
            var pronunciations = try ipa.components(separatedBy: Self.ipaSeparator).map { ipa in
                try Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .aiAnswer,
                    sources: [.generated],
                    confidence: confidence ?? StoreConstants.rareNameConfidence,
                    reviewed: false
                )
            }
            if let language {
                guard let tag = LanguageTag(language) else {
                    throw DictionaryReadError.damaged("rare_name \(key): unknown lang")
                }
                pronunciations.append(
                    try Pronunciation(
                        ipa: nativeIPA ?? "",
                        language: tag,
                        label: .original,
                        sources: nativeSources?.components(separatedBy: Self.codeSeparator)
                            .map(SourceCode.init(rawValue:)) ?? [.generated],
                        confidence: StoreConstants.rareNameConfidence,
                        reviewed: isNativeReviewed,
                        written: written.map { NativeSpelling($0, traditional: traditional) }
                    ))
            }
            return try Entry(
                spelling: display, kind: .name, pronunciations: pronunciations, detail: detail)
        } catch let error as DictionaryReadError {
            throw error
        } catch {
            throw .damaged("rare_name \(key): \(error)")
        }
    }

    /// Writes the row.
    ///
    /// - Parameter database: The new file's connection.
    /// - Throws: An error of SQLite.
    internal func insert(into database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO rare_name (\(Self.columns)) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                key, spelling, popularity, detail, ipa, confidence, language, nativeIPA, written,
                traditional, nativeSources, isNativeReviewed,
            ])
    }
}
