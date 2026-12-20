import Foundation
import PronounceKit
import SwiftSoup

/// The importer of the VOA Pronunciation Guide, from M1's snapshot (`05` §3, D-170).
///
/// Only the entries' detail pages are read, each with a name, VOA's own respelling, and usually
/// a region (D-177). A name takes the capitals of D-171 and the kind of D-172; its context and
/// spelling are found as for Say How? (D-176, REQ-IMP-4), and its region is the detail.
internal struct VOAImporter: SourceImporter {
    /// The folder of the detail pages inside the archive.
    private static let detailFolder = "/detail/"

    /// How many parts of a page's path name it in the log: its folder and its file.
    private static let locationParts = 2

    /// The extension of a page.
    private static let pageExtension = ".html"

    /// The heading that holds the name.
    private static let nameSelector = "h3"

    /// The paragraph after the question "How do you say …?", which holds the respelling.
    private static let respellingSelector = "h2 + p"

    /// The heading before the region.
    private static let regionHeadingSelector = "h4"

    /// The text of the heading before the region.
    private static let regionHeading = "Region"

    /// The fewest words of a name without a comma that make it a person (D-172).
    private static let fewestPersonWords = 2

    /// The most words of a name without a comma that make it a person (D-172).
    private static let mostPersonWords = 3

    /// The number a page is named for, so pages are read in VOA's order.
    ///
    /// - Parameter path: The page's path.
    /// - Returns: Its number, or 0 when it has none.
    private static func pageNumber(_ path: String) -> Int {
        let name = path.split(separator: "/").last ?? ""
        return Int(name.dropLast(pageExtension.count)) ?? 0
    }

    /// The parts of a detail page.
    ///
    /// - Parameter html: The page.
    /// - Returns: Its name, respelling, and region, or nil when it is not a detail page.
    private static func page(_ html: String) -> VOAPage? {
        do {
            let document = try SwiftSoup.parse(html)
            guard let name = try document.select(nameSelector).first()?.text() else {
                return nil
            }
            let respelling = try document.select(respellingSelector).first()?.text() ?? ""
            var region = ""
            for heading in try document.select(regionHeadingSelector).array()
            where try SnapshotText.plain(heading.text()) == regionHeading {
                region = try heading.nextElementSibling()?.text() ?? ""
            }
            return VOAPage(
                name: SnapshotText.plain(name),
                respelling: SnapshotText.plain(respelling),
                region: SnapshotText.plain(region)
            )
        } catch {
            return nil
        }
    }

    /// Reads one page.
    ///
    /// - Parameter page: The page's name, respelling, and region.
    /// - Returns: Its record.
    /// - Throws: `RejectReason` when its name or respelling cannot be read, no part of the name
    ///   fits, or the record breaks a rule.
    internal static func record(from page: VOAPage)
        throws(RejectReason) -> Record
    {
        guard !page.respelling.isEmpty else {
            throw .noRespelling
        }
        guard let name = RespelledName(VOACapitals.capitalized(page.name)) else {
            throw .unreadableName
        }
        let kind = kind(of: name)
        // D-366: a hyphen between spaces is a hyphen inside a word, before the pieces are
        // counted. D-196: a respelling with more pieces than the name has words.
        guard let lined = name.lined(VOAReader.closingSpacedHyphens(page.respelling)) else {
            throw .nothingFits
        }
        let ipa: AmericanIPA
        do {
            ipa = try VOAReader.read(lined)
        } catch {
            throw .notation(error)
        }
        guard
            let spelling = PronouncedPart.part(
                of: name.context,
                surname: name.surname,
                readings: [ipa],
                kind: kind
            )
        else {
            throw .nothingFits
        }
        do {
            return try Record(
                spelling: spelling,
                kind: kind,
                pronunciations: [RecordPronunciation(ipa: ipa.text)],
                context: name.context,
                detail: page.region.isEmpty ? nil : page.region
            )
        } catch {
            throw .record(error)
        }
    }

    /// A name's kind (D-172): a person when written "SURNAME, GIVEN", or without a comma with
    /// two or three words; a topic otherwise.
    ///
    /// - Parameter name: The name.
    /// - Returns: The kind.
    private static func kind(of name: RespelledName) -> EntryKind {
        if name.surname != nil {
            return .person
        }
        return (fewestPersonWords...mostPersonWords).contains(name.wordCount) ? .person : .topic
    }

    /// Reads the snapshot.
    ///
    /// - Parameters:
    ///   - data: The snapshot archive's bytes.
    ///   - file: The archive's path, for errors.
    /// - Returns: One record for each page that reads, the rejected pages, and the count.
    /// - Throws: `PipelineError.unreadableFile` when the archive cannot be read.
    internal func importRows(from data: Data, file: String) throws(PipelineError) -> ImportResult {
        let files = try TarArchive.files(in: data, file: file)
        let pages = files.filter { path, _ in
            path.contains(Self.detailFolder) && path.hasSuffix(Self.pageExtension)
        }
        .sorted { lhs, rhs in Self.pageNumber(lhs.key) < Self.pageNumber(rhs.key) }
        var records: [Record] = []
        var rejects: [RejectedRow] = []
        for (path, bytes) in pages {
            let location = String(
                path.split(separator: "/").suffix(Self.locationParts).joined(separator: "/"))
            guard let html = String(data: bytes, encoding: .utf8),
                let page = Self.page(html)
            else {
                rejects.append(RejectedRow(location: location, reason: .malformedRow, text: ""))
                continue
            }
            do throws(RejectReason) {
                records.append(try Self.record(from: page))
            } catch {
                let text = "\(page.name)\t\(page.respelling)"
                rejects.append(RejectedRow(location: location, reason: error, text: text))
            }
        }
        return ImportResult(
            rowsRead: pages.count,
            records: records,
            rejects: rejects,
            nullsSkipped: 0,
            flapsWithoutT: []
        )
    }
}
