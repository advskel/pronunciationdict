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

    /// `05` table 3.2 (D-167, D-394): the words of an infobox's name that give each kind, in the
    /// order the rows are tried; a musical artist that is a group is decided before them, and
    /// the first row keeps two names out of the rows after it.
    internal static let infoboxKinds: [(kind: EntryKind, words: [String])] = [
        (.topic, ["character encoding", "programming language"]),
        (.name, ["given name", "surname"]),
        (.fiction, ["character", "fictional", "comics species"]),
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
                "pageant titleholder", "personality", "roman emperor", "author", "gymnast",
                "youtuber", "streamer", "driver", "rider", "fencer", "climber", "dancer", "judge",
                "sailor", "skier", "ski racer", "sports announcer", "police officer",
                "serial killer", "director", "ambassador", "hindu leader",
            ]
        ),
        (
            .brand,
            [
                "company", "brand", "airline", "broadcasting", "television channel", "newspaper",
                "record label", "publisher", "software", "website", "online service", "os",
                "automobile", "product", "information appliance", "mobile phone",
                "computing device", "restaurant", "brewery", "winery", "distillery", "toy",
                "law firm", "cryptocurrency",
            ]
        ),
        (
            .organization,
            [
                "organization", "organisation", "political party", "university", "college",
                "school", "club", "team", "military unit", "agency", "legislature", "parliament",
                "hospital", "union", "institute", "sports league", "fraternity",
            ]
        ),
        (
            .title,
            [
                "film", "television", "book", "album", "song", "video game", "game", "play", "poem",
                "opera", "musical", "musical composition", "short story", "magazine", "journal",
                "comic strip", "comic book title", "graphic novel", "animanga", "media franchise",
                "podcast", "artwork", "anthem", "medieval text", "manuscript", "stage production",
            ]
        ),
        (.medicine, ["drug", "drugbox", "vaccine"]),
        (
            .myth,
            [
                "deity", "mythical creature", "mythical character", "folk tale", "religion",
                "religious text", "buddha", "hindu term", "halacha", "christian denomination",
            ]
        ),
        (
            .language,
            [
                "language", "ethnic group", "ethnonym", "dialect", "first nation", "tribe",
                "writing system",
            ]
        ),
        (
            .science,
            [
                "planet", "constellation", "celestial object", "lunar mare", "crater", "comet",
                "galaxy", "open cluster", "meteor shower", "taxobox", "speciesbox", "subspeciesbox",
                "infraspeciesbox", "hybridbox", "virusbox", "breed", "dogbreed", "cultivar",
                "grape variety", "chembox", "mineral", "rock", "rockunit", "geologic timespan",
                "medical condition", "anatomy", "microanatomy", "embryology", "bone", "muscle",
                "brain", "artery", "vein", "nerve", "cell", "enzyme", "gene", "protein", "particle",
                "animal", "medical intervention", "interventions", "diagnostic",
                "periodic table group",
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
                "new zealand suburb", "museum", "monastery", "waterfall", "dam", "tunnel", "cave",
                "temple", "zoo", "prison", "hotel", "continent", "landform", "shopping mall",
                "observatory", "sssi", "kibbutz", "spring", "federal subject", "political division",
            ]
        ),
    ]

    /// `05` table 3.2: an infobox named "name" alone gives `name` (D-167).
    internal static let nameInfobox = "name"

    /// D-167: the infobox that gives `organization` for a group and `person` otherwise.
    internal static let musicalArtistInfobox = "musical artist"

    /// D-167: the `background` value of a musical group.
    internal static let groupBackground = "group_or_band"

    /// D-455: how a short description begins that speaks of the page and not of its subject, in
    /// small letters.
    internal static let pageDescriptionStarts = [
        "index of ", "list about ", "list and ", "list for ", "list of ", "navigational template ",
        "overview of and topical guide ", "page discussing ", "series of articles ",
        "sub-list of ", "sublist of ", "topics referred to ",
    ]

    /// D-455: what a short description says, wherever it stands, only when it speaks of the page,
    /// in small letters.
    internal static let pageDescriptionPhrases = [
        "disambiguation", "name list", "prosopographical list", "set index", "wikipedia article",
    ]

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
