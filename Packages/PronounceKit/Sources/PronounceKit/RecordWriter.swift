/// Writes a record as one line in the layout of `04` §2's example (REQ-REC-2, D-86).
///
/// The fields come in the order of the table, with `, ` and `: ` between items. `lang` and
/// `tags` are always written; `context`, `detail`, `ref`, `label`, `written`, `traditional`, and
/// an original's `ipa` only when set; `reviewed` only when false (D-158, REQ-ENT-10). Text is
/// UTF-8, with only the escapes JSON requires.
public enum RecordWriter {
    /// The escapes JSON gives a name, for the characters that must be escaped.
    private static let namedEscapes: [Unicode.Scalar: String] = [
        "\"": "\\\"", "\\": "\\\\", "\n": "\\n", "\r": "\\r", "\t": "\\t", "\u{08}": "\\b",
        "\u{0C}": "\\f",
    ]

    /// The first character that need not be escaped: those below it are control characters.
    private static let firstPrintable: UInt32 = 0x20

    /// The hexadecimal digits of a `\u` escape.
    private static let escapeDigits = 4

    /// The radix of a `\u` escape.
    private static let hexadecimal = 16

    /// Writes a record.
    ///
    /// - Parameter record: The record.
    /// - Returns: One line, without a newline.
    public static func line(for record: Record) -> String {
        var items = [
            item("spelling", string(record.spelling)), item("kind", string(record.kind.code)),
        ]
        if !record.context.isEmpty {
            items.append(item("context", string(record.context)))
        }
        if let detail = record.detail {
            items.append(item("detail", string(detail)))
        }
        if let reference = record.reference {
            items.append(item("ref", string(reference)))
        }
        let prons = record.pronunciations.map(object(for:))
        items.append(item("prons", "[" + prons.joined(separator: ", ") + "]"))
        return "{" + items.joined(separator: ", ") + "}"
    }

    /// Writes one pronunciation as an object.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: Its JSON object.
    private static func object(for pronunciation: RecordPronunciation) -> String {
        // REQ-ENT-10: a native form may have no sound.
        var items =
            pronunciation.ipa.isEmpty ? [] : [item("ipa", string(pronunciation.ipa))]
        items.append(item("lang", string(pronunciation.language.code)))
        if let label = pronunciation.label {
            items.append(item("label", string(label.code)))
        }
        if let written = pronunciation.written {
            items.append(item("written", string(written.text)))
            if let traditional = written.traditional {
                items.append(item("traditional", string(traditional)))
            }
        }
        let tags = pronunciation.tags.map { string($0.code) }
        items.append(item("tags", "[" + tags.joined(separator: ", ") + "]"))
        if !pronunciation.reviewed {
            items.append(item("reviewed", "false"))
        }
        return "{" + items.joined(separator: ", ") + "}"
    }

    /// Writes one item of an object.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - value: The value, already written as JSON.
    /// - Returns: The key and the value.
    private static func item(_ key: String, _ value: String) -> String {
        string(key) + ": " + value
    }

    /// Writes text as a JSON string.
    ///
    /// - Parameter text: The text.
    /// - Returns: The text in quotes, with only the escapes JSON requires.
    internal static func string(_ text: String) -> String {
        var written = "\""
        for scalar in text.unicodeScalars {
            if let escape = namedEscapes[scalar] {
                written += escape
            } else if scalar.value < firstPrintable {
                let digits = String(scalar.value, radix: hexadecimal)
                written +=
                    "\\u" + String(repeating: "0", count: escapeDigits - digits.count)
                    + digits
            } else {
                written.unicodeScalars.append(scalar)
            }
        }
        return written + "\""
    }
}
