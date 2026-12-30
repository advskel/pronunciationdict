import Foundation
import PronounceKit
import PronounceStore

/// The two lists (REQ-GEN-14, REQ-GEN-15).
extension ListNamesCommand {
    /// The rows of the well-known people without an entry (REQ-GEN-14).
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    ///   - taken: What the last build has.
    /// - Returns: The rows, and what to say of them.
    /// - Throws: `PipelineError` when a pinned file is missing or broken.
    internal static func people(root: URL, manifest: Manifest, taken: TakenNames)
        throws(PipelineError) -> (rows: [String], report: [String])
    {
        let people = try KnownPeople(root: root, manifest: manifest)
        let missing = people.missing(from: taken)
        let others = people.otherwiseNamed(in: taken)
        let slips = ArticleSpelling(
            of: try DirectAnswers(list: .knownPeople, root: root).answeredNames(),
            titles: people.titles,
            people: Set(people.people.map { ExactText($0.name) }),
            except: try SamePeople.read(root: root)
        )
        .toAsk
        let rows =
            (others + slips.map(\.title)).map { DirectQuestion(name: $0, hint: "").row }
            + missing.map { person in
                DirectQuestion(
                    name: person.name, hint: WorldCountries.line(of: person.countries)
                ).row
            }
        let report = [
            "\(missing.count) of \(people.people.count) people",
            "\(missing.count { $0.area == .other }) from outside the West",
            "\(missing.count { $0.area == .unknown }) of unknown countries",
            "\(others.count) others whom the dictionary says by another name",
            "\(slips.count) whose name has a slip that changes its sound",
        ]
        return (rows, report)
    }

    /// The rows of the names without an entry (REQ-GEN-15).
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    ///   - rows: The search keys of the last build.
    /// - Returns: The rows, and what to say of them.
    /// - Throws: `PipelineError` when a pinned file is missing or broken.
    internal static func names(root: URL, manifest: Manifest, rows: [SearchKeyRow])
        throws(PipelineError) -> (rows: [String], report: [String])
    {
        var tables: [NameTally] = []
        for source in [PipelineConstants.wikidataEveryone, PipelineConstants.openAlex] {
            let file = try RawFile.checked(source.rawValue, root: root, manifest: manifest)
            tables.append(try NameTally(url: file.url, path: file.path))
        }
        let file = try RawFile.checked(
            PipelineConstants.jmnedict.rawValue, root: root, manifest: manifest)
        let japanese = try JapaneseNames(url: file.url, path: file.path)
        let missing = MissingNames(
            tables: tables, japanese: japanese.characters.keys, rows: rows)
        let world = WorldCountries(
            text: try DirectRunner.text(PipelineConstants.westPath, root: root))
        let (names, left) = missing.toAsk(world: world)
        let lines = names.map { name in
            let countries = name.mainCountries.map(WorldCountries.name(of:))
            return DirectQuestion(
                name: name.spelling, hint: WorldCountries.line(of: countries)
            ).row
        }
        let western = names.count { name in
            name.mainCountries.first.map(world.area(country:)) == .west
        }
        let report =
            ["\(names.count) names", "\(western) of the West and Latin America"]
            + left.map { "left out, \($0.key.name): \($0.value)" }.sorted()
        return (lines, report)
    }
}
