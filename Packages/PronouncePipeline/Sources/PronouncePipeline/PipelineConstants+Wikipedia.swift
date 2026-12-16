import PronounceKit

/// The Wikipedia crawl's requests and snapshot, and the infoboxes and titles that give a
/// Wikipedia record its kind (REQ-SRC-4, D-155, D-167).
extension PipelineConstants {
    /// D-24: Wikipedia's API, which the crawl asks one request at a time.
    internal static let wikipediaAPI = "https://en.wikipedia.org/w/api.php"

    /// REQ-SRC-4: the template whose articles are crawled.
    internal static let wikipediaTemplate = "Template:IPAc-en"

    /// The titles of one list request: the most a client without higher limits may ask for.
    internal static let wikipediaListBatch = 500

    /// REQ-SRC-4: the titles of one lead request.
    internal static let wikipediaLeadBatch = 50

    /// REQ-SRC-4: the most seconds of replication lag a request accepts (`maxlag`).
    internal static let wikipediaMaxLag = 5

    /// D-155: the fewest seconds to wait when the server reports lag or a rate limit.
    internal static let wikipediaPauseSeconds = 5

    /// D-155: how many times one request is tried while the server asks to wait.
    internal static let wikipediaAttempts = 30

    /// D-155: the crawl's work folder, in Wikipedia's folder under `data/raw/`.
    internal static let wikipediaWorkFolder = "work"

    /// D-155: the start of the snapshot's name, which its date and extension follow.
    internal static let wikipediaSnapshotPrefix = "wikipedia-"

    /// D-155: the snapshot's extension.
    internal static let wikipediaSnapshotExtension = ".jsonl.gz"

    /// `05` table 3.2 (D-167): the words of an infobox's name that give each kind, in the order
    /// the rows are tried; a musical artist that is a group is decided before them.
    internal static let infoboxKinds: [(kind: EntryKind, words: [String])] = [
        (.name, ["given name", "surname"]),
        (
            .person,
            [
                "person", "biography", "officeholder", "musical artist", "artist", "writer", "poet",
                "philosopher", "scientist", "academic", "royalty", "monarch", "noble",
                "sportsperson", "athlete", "player", "coach", "military person", "criminal",
                "saint", "clergy", "christian leader", "pope", "pharaoh", "economist", "actor",
                "comedian", "presenter", "model", "astronaut", "architect", "engineer",
                "theologian", "scholar", "composer", "creator", "designer", "journalist", "chef",
                "spy", "cricketer", "golfer", "boxer", "wrestler", "martial artist", "judoka",
                "swimmer", "cyclist", "skater", "curler", "racing driver", "politician",
                "pageant titleholder", "personality", "roman emperor", "author",
            ]
        ),
        (
            .organization,
            [
                "company", "organization", "organisation", "political party", "university",
                "college", "school", "club", "team", "military unit", "airline", "agency",
                "legislature", "parliament", "broadcasting", "newspaper", "record label",
                "hospital", "union",
            ]
        ),
        (
            .place,
            [
                "settlement", "place", "country", "county", "state", "province", "region",
                "district", "municipality", "commune", "comune", "dimos", "subdivision", "city",
                "town", "village", "neighborhood", "neighbourhood", "island", "islands", "river",
                "body of water", "lake", "mountain", "hill", "valley", "forest", "glacier",
                "peninsula", "peninsulas", "protected area", "park", "ecoregion", "street", "road",
                "bridge", "station", "building", "historic site", "castle", "church", "lighthouse",
                "venue", "stadium", "airport", "constituency", "electorate", "dependency", "nrhp",
                "world heritage site", "military installation", "russian inhabited locality",
                "new zealand suburb",
            ]
        ),
    ]

    /// `05` table 3.2: an infobox named "name" alone gives `name` (D-167).
    internal static let nameInfobox = "name"

    /// D-167: the infobox that gives `organization` for a group and `person` otherwise.
    internal static let musicalArtistInfobox = "musical artist"

    /// D-167: the `background` value of a musical group.
    internal static let groupBackground = "group_or_band"

    /// D-167: the endings of a title that give `name`.
    internal static let nameTitleEndings = [" (surname)", " (given name)", " (name)"]

    /// D-167, D-221: the words and phrases of a peerage or a family tie, which make a title
    /// "X, Y" a person's.
    internal static let peeragePhrases: [String] = [
        "lord", "lady", "baron", "baroness", "baronet", "viscount", "viscountess", "vicomte",
        "earl", "countess", "comte", "comtesse", "marquess", "duke", "duchess",
        "king of", "queen of", "son of", "daughter of",
    ]
}
