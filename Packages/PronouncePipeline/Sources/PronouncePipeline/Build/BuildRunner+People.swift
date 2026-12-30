import PronounceKit

/// What the build knows of the well-known people beyond the AI's answers (D-523, D-525, D-537).
extension BuildRunner {
    /// Gives the merge what Wikidata says of the well-known people: how well known they are
    /// (D-525), and whom the app has under two spellings (D-523).
    ///
    /// - Parameters:
    ///   - merger: The merge.
    ///   - asked: The names of the people with an answer.
    ///   - manifest: The manifest.
    /// - Throws: `PipelineError` when a listed file is missing, unreadable, or invalid.
    internal func addPeople(to merger: inout Merger, asked: [String], manifest: Manifest)
        throws(PipelineError)
    {
        let code = PipelineConstants.wikidataKnown.rawValue
        guard manifest.sources.contains(where: { $0.code == code }) else {
            return
        }
        let known = try KnownPeople(root: root, manifest: manifest)
        merger.fame = known.fame
        let table = try SamePeople.read(root: root)
        let spellings = ArticleSpelling(
            of: asked,
            titles: known.titles,
            people: Set(known.people.map { ExactText($0.name) }),
            except: table
        )
        merger.spellingsOfPeople = spellings
        var articles = known.titles
        for (spelling, name) in spellings.asked {
            articles[spelling] = known.titles[ExactText(name)]
        }
        merger.articlesOfPeople = articles
        let names = Set(table.rows.map { ExactText($0.name) })
        let facts = known.people.map { (ExactText($0.name), $0) }.filter { names.contains($0.0) }
        merger.samePeople = SamePeopleStep(
            people: table, facts: Dictionary(facts) { first, _ in first })
    }
}
