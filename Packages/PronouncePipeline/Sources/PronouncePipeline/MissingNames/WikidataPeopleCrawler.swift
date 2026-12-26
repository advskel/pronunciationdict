import Foundation

/// Counts the names of Wikidata's people into one table (D-494, REQ-SRC-5).
///
/// QLever answers in slices, 1.9 GB in all, which stay in `data/work/` until the table is made, so
/// a run that is cut off goes on where it stopped.
internal struct WikidataPeopleCrawler {
    /// The languages of the labels, in the order in which a person's name is taken: English, the
    /// one for all languages, and others in Latin letters.
    private static let languages = [
        "en", "mul", "tr", "az", "uz", "id", "ms", "vi", "sw", "ha", "yo", "ig", "so", "tk", "ku",
        "zu", "xh", "mg", "fr", "de", "es", "nl", "pl", "sq",
    ]

    /// How many of them are asked for every person; the others only for one without an English
    /// label.
    private static let mainLanguages = 2

    /// The items of the kinds given name and family name.
    private static let nameKinds = "wd:Q101352 wd:Q202444 wd:Q12308941 wd:Q11879590 wd:Q3409032"

    /// The rows of a slice of labels.
    private static let labelRows = 2_500_000

    /// The rows of a slice of numbers.
    private static let numberRows = 4_000_000

    /// Does the network's work.
    internal let transport: any Transport

    /// Waits between two questions.
    internal let pause: any Pause

    /// The repository's folder.
    internal let root: URL

    /// The date, for the table's name.
    internal let date: String

    /// Says how far the run is.
    internal let report: @Sendable (String) -> Void

    /// The folder of the slices.
    private var work: URL {
        root.appendingPathComponent(PipelineConstants.workFolder)
            .appendingPathComponent(PipelineConstants.wikidataEveryone.rawValue)
    }

    /// The number of an item of Wikidata; other things with a label, such as words, have none.
    ///
    /// - Parameter cell: The item's address.
    /// - Returns: The number.
    private static func number(_ cell: Substring) -> UInt32? {
        WikidataTable.item(cell).flatMap { $0.first == "Q" ? UInt32($0.dropFirst()) : nil }
    }

    /// The question for the labels of people in a language.
    ///
    /// - Parameter language: The language.
    /// - Returns: The question's conditions.
    private static func people(in language: String) -> String {
        let label = #"?h wdt:P31 wd:Q5 ; rdfs:label ?l . FILTER(LANG(?l)="\#(language)")"#
        return languages.prefix(mainLanguages).contains(language)
            ? label : label + #" MINUS { ?h rdfs:label ?e . FILTER(LANG(?e)="en") }"#
    }

    /// Asks everything not asked yet and writes the table.
    ///
    /// - Returns: The table's path in the repository and its hash.
    /// - Throws: `PipelineError` when a question fails or a file cannot be read or written.
    internal func crawl() async throws(PipelineError) -> (path: String, sha256: String) {
        let codes = try await countryCodes()
        var lands: [UInt32: Set<String>] = [:]
        try await each(
            "country",
            "?h wdt:P31 wd:Q5 ; wdt:P27 ?c",
            selecting: "?h ?c",
            rows: Self.numberRows
        ) { item, value in
            if let land = Self.number(value).flatMap({ codes[$0] }) {
                lands[item, default: []].insert(land)
            }
        }
        let articles = try await articleCounts()
        var tally = NameTally()
        var seen: Set<UInt32> = []
        for language in Self.languages {
            try await each(
                "l_\(language)",
                Self.people(in: language),
                selecting: "?h ?l",
                rows: Self.labelRows
            ) { item, value in
                let name = WikidataTable.label(value).text.replacing("\\\"", with: "\"")
                if name.contains(where: { $0.isASCII && $0.isLetter }), seen.insert(item).inserted {
                    tally.add(
                        person: name, countries: lands[item] ?? [], articles: articles[item] ?? 0)
                }
            }
            report("\(seen.count) people with the labels in \(language)")
        }
        try await each(
            "items",
            "VALUES ?c { \(Self.nameKinds) } ?i wdt:P31 ?c ; rdfs:label ?l . "
                + #"FILTER(LANG(?l) IN ("en","mul"))"#,
            selecting: "?i ?l",
            rows: Self.labelRows
        ) { _, value in
            let name = WikidataTable.bare(WikidataTable.label(value).text)
            if name.first?.isUppercase == true, !name.contains(where: \.isWhitespace) {
                tally.list(name)
            }
        }
        return try write(tally)
    }

    /// How many Wikipedias have an article about each person who has any.
    ///
    /// - Returns: The numbers by the person's item.
    /// - Throws: `PipelineError` when the question fails.
    private func articleCounts() async throws(PipelineError) -> [UInt32: Int] {
        var articles: [UInt32: Int] = [:]
        try await each(
            "links",
            "?h wdt:P31 wd:Q5 ; wikibase:sitelinks ?n . FILTER(?n >= 1)",
            selecting: "?h ?n",
            rows: Self.numberRows
        ) { item, value in
            articles[item] = Int(value)
        }
        return articles
    }

    /// The ISO code of each country, or its name when it has none.
    ///
    /// - Returns: The codes and names by the country's item.
    /// - Throws: `PipelineError` when the question fails.
    private func countryCodes() async throws(PipelineError) -> [UInt32: String] {
        var countries: [UInt32: String] = [:]
        try await each(
            "names",
            #"{ SELECT DISTINCT ?c WHERE { ?h wdt:P27 ?c } } ?c rdfs:label ?l . "#
                + #"FILTER(LANG(?l)="en")"#,
            selecting: "?c ?l",
            rows: Self.labelRows
        ) { item, value in
            // A comma parts the countries in the table.
            countries[item] = WikidataTable.label(value).text.replacing(",", with: "")
        }
        try await each(
            "codes", "?c wdt:P297 ?l", selecting: "?c ?l", rows: Self.labelRows
        ) { item, value in
            countries[item] = WikidataTable.label(value).text
        }
        return countries
    }

    /// Asks one question, slice by slice, and goes through the rows.
    ///
    /// - Parameters:
    ///   - name: The name of its files.
    ///   - conditions: What it asks.
    ///   - columns: The two columns, an item and a value.
    ///   - rows: The rows of a slice.
    ///   - body: Gets each row's item and value.
    /// - Throws: `PipelineError` when a slice cannot be downloaded or is no table.
    private func each(
        _ name: String,
        _ conditions: String,
        selecting columns: String,
        rows: Int,
        _ body: (UInt32, Substring) -> Void
    ) async throws(PipelineError) {
        var slice = 0
        var found = rows
        while found == rows {
            let file = work.appendingPathComponent("\(name).\(slice).tsv")
            if !FileManager.default.fileExists(atPath: file.path) {
                try await ask(
                    "SELECT \(columns) WHERE { \(conditions) } LIMIT \(rows) "
                        + "OFFSET \(slice * rows)",
                    header: columns,
                    to: file
                )
            }
            guard let data = FileManager.default.contents(atPath: file.path) else {
                throw .missingInput(file.path)
            }
            found = -1
            for line in data.split(separator: UInt8(ascii: "\n")) {
                found += 1
                let text = String(bytes: line, encoding: .utf8) ?? ""
                let cells = text.split(separator: "\t", maxSplits: 1)
                if cells.count > 1, let item = Self.number(cells[0]) {
                    body(item, cells[1])
                }
            }
            slice += 1
        }
    }

    /// Downloads the answer to a question.
    ///
    /// - Parameters:
    ///   - question: The question.
    ///   - header: The columns its first line must name.
    ///   - file: Where the answer goes.
    /// - Throws: `PipelineError` when it cannot be downloaded or is no whole table.
    private func ask(_ question: String, header: String, to file: URL)
        async throws(PipelineError)
    {
        var components = URLComponents(string: PipelineConstants.qlever)
        components?.queryItems = [
            URLQueryItem(name: "query", value: PipelineConstants.wikidataPrefixes + question),
            URLQueryItem(name: "action", value: "tsv_export"),
        ]
        let encoded = components?.percentEncodedQuery?.replacing("+", with: "%2B")
        components?.percentEncodedQuery = encoded
        guard let url = components?.url else {
            throw .downloadFailed(url: PipelineConstants.qlever, reason: "not an address")
        }
        let partial = file.appendingPathExtension("partial")
        do {
            try FileManager.default.createDirectory(
                at: work, withIntermediateDirectories: true)
        } catch {
            throw .writeFailed(path: work.path, reason: error.localizedDescription)
        }
        try await transport.download(
            from: url, userAgent: PipelineConstants.userAgent, to: partial)
        let data = FileManager.default.contents(atPath: partial.path) ?? Data()
        // QLever writes an error, such as a time limit reached, into the answer itself.
        let expected = Data((header.replacing(" ", with: "\t") + "\n").utf8)
        guard data.starts(with: expected), data.last == UInt8(ascii: "\n"),
            !data.suffix(PipelineConstants.qleverErrorBytes).contains(Data("exception".utf8))
        else {
            throw .downloadFailed(url: url.absoluteString, reason: "the answer is not whole")
        }
        try SafeFile.move(partial, to: file)
        report("answered \(file.lastPathComponent)")
        await pause.wait(seconds: PipelineConstants.qleverPauseSeconds)
    }

    /// Writes the table and removes the slices.
    ///
    /// - Parameter tally: The counts.
    /// - Returns: The table's path in the repository and its hash.
    /// - Throws: `PipelineError.writeFailed`.
    private func write(_ tally: NameTally) throws(PipelineError) -> (path: String, sha256: String) {
        let path =
            "\(PipelineConstants.rawFolder)/\(PipelineConstants.wikidataEveryone.rawValue)/"
            + "names-\(date).tsv.gz"
        let table = root.appendingPathComponent(path)
        let bytes = Data(tally.rows.map { $0 + "\n" }.joined().utf8)
        try SafeFile.write(try GzipWriter.gzip(bytes), to: table)
        try? FileManager.default.removeItem(at: work)
        return (path, FileHash.sha256(of: table) ?? "")
    }
}
