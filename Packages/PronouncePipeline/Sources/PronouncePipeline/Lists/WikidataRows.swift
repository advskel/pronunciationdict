import Foundation

/// The rows of a Wikidata query's answer, as the lists of D-389, D-399, and D-403 write it in
/// JSON: each row an item, its English label, a count that ranks it, and what else the query
/// asks for: a state, a description, a universe.
internal struct WikidataRows: Equatable {
    /// One row of the answer.
    internal struct Row: Equatable {
        /// The item's address, which ties the rows of one item together.
        internal let item: String

        /// The item's English label.
        internal let label: String

        /// The count that ranks the item: its Wikipedia editions, or for a name the Wikipedia
        /// articles about the people who carry it (D-389).
        internal let count: Int

        /// The US state the item lies in, if the row names one.
        internal var state: String?

        /// The item's English description, if the row has one.
        internal var description: String?

        /// The narrative universe the item is from, if the row names one (D-403).
        internal var universe: String?

        /// Whether the row counts the item as an organization other than a company (REQ-CAT-1).
        internal var isOrganization = false
    }

    /// The answer, as a SPARQL query service writes it in JSON.
    private struct Answer: Decodable {
        /// The rows.
        let results: Rows
    }

    /// The rows of the answer.
    private struct Rows: Decodable {
        /// The rows, each with a value for each name the query selects.
        let bindings: [Binding]
    }

    /// One row as the answer writes it.
    private struct Binding: Decodable {
        /// The item.
        let item: Value

        /// The English label.
        let label: Value

        /// The count, as text.
        let n: Value  // swiftlint:disable:this identifier_name - the query's name for it

        /// The state's English label, when the query asks for one and the item has it.
        let state: Value?

        /// The item's English description, when the query asks for it and the item has one.
        let description: Value?

        /// The English label of the item's narrative universe, when the query asks for it.
        let universe: Value?

        /// How many kinds of organization the item is, as text, when the query counts them.
        let organization: Value?
    }

    /// One value of a row.
    private struct Value: Decodable {
        /// The value, as text.
        let value: String
    }

    /// The rows, in the answer's order.
    internal let rows: [Row]

    /// Reads a query's answer (D-389).
    ///
    /// - Parameters:
    ///   - data: The answer's bytes, JSON.
    ///   - file: The answer's path, for errors.
    /// - Returns: The rows.
    /// - Throws: `PipelineError.unreadableFile` when the answer is not a query's JSON with an
    ///   item, a label, and a count in each row, or a count is not a whole number.
    internal static func read(_ data: Data, file: String) throws(PipelineError) -> Self {
        let answer: Answer
        do {
            answer = try JSONDecoder().decode(Answer.self, from: data)
        } catch {
            throw .unreadableFile(file: file, reason: "\(error)")
        }
        var read: [Row] = []
        for binding in answer.results.bindings {
            guard let count = Int(binding.n.value) else {
                throw .unreadableFile(
                    file: file, reason: "the count of \(binding.label.value) is not a number")
            }
            read.append(
                Row(
                    item: binding.item.value,
                    label: binding.label.value,
                    count: count,
                    state: binding.state?.value,
                    description: binding.description?.value,
                    universe: binding.universe?.value,
                    isOrganization: (Int(binding.organization?.value ?? "") ?? 0) > 0
                ))
        }
        return Self(rows: read)
    }
}
