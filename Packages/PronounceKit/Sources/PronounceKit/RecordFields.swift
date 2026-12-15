/// Reads the fields of one JSON object of a record strictly: every key known, no null, and each
/// value of its JSON type (REQ-REC-3).
internal struct RecordFields {
    /// The object.
    private let container: KeyedDecodingContainer<RecordKey>

    /// Opens an object and checks that it has only known keys.
    ///
    /// - Parameters:
    ///   - decoder: The decoder at the object.
    ///   - known: The keys the table of `04` §2 lists for this object.
    /// - Throws: `RecordError` for an unknown key, or `DecodingError` when the value is not an
    ///   object.
    internal init(decoder: any Decoder, known: Set<String>) throws {
        container = try decoder.container(keyedBy: RecordKey.self)
        if let unknown = container.allKeys.map(\.stringValue).sorted().first(where: { key in
            !known.contains(key)
        }) {
            throw RecordError(field: unknown, problem: .unknownField)
        }
    }

    /// Reads one field.
    ///
    /// - Parameters:
    ///   - type: The value's type.
    ///   - key: The field's name.
    ///   - isRequired: Whether the field must be present.
    /// - Returns: The value, or nil when an optional field is absent.
    /// - Throws: `RecordError` for an absent required field, a null, or a value of another type.
    internal func value<Value: Decodable>(_ type: Value.Type, _ key: String, isRequired: Bool)
        throws -> Value?
    {
        let codingKey = RecordKey(stringValue: key)
        guard container.contains(codingKey) else {
            guard !isRequired else {
                throw RecordError(field: key, problem: .missingField)
            }
            return nil
        }
        if try container.decodeNil(forKey: codingKey) {
            throw RecordError(field: key, problem: .nullValue)
        }
        do {
            return try container.decode(type, forKey: codingKey)
        } catch {
            throw RecordError(field: key, problem: .wrongType)
        }
    }

    /// Reads an optional array of strings, naming each element's index in an error, so that a
    /// null inside the array is reported as a null (REQ-REC-3, R1-22).
    ///
    /// - Parameter key: The field's name.
    /// - Returns: The strings, or none when the field is absent.
    /// - Throws: `RecordError` for a null, a value that is not an array, or an element that is
    ///   null or not a string.
    internal func strings(_ key: String) throws -> [String] {
        let codingKey = RecordKey(stringValue: key)
        guard container.contains(codingKey) else {
            return []
        }
        if try container.decodeNil(forKey: codingKey) {
            throw RecordError(field: key, problem: .nullValue)
        }
        var array: any UnkeyedDecodingContainer
        do {
            array = try container.nestedUnkeyedContainer(forKey: codingKey)
        } catch {
            throw RecordError(field: key, problem: .wrongType)
        }
        var elements: [String] = []
        while !array.isAtEnd {
            let field = "\(key)[\(array.currentIndex)]"
            if try array.decodeNil() {
                throw RecordError(field: field, problem: .nullValue)
            }
            do {
                elements.append(try array.decode(String.self))
            } catch {
                throw RecordError(field: field, problem: .wrongType)
            }
        }
        return elements
    }

    /// Reads a required array of objects, naming each element's index in an error.
    ///
    /// - Parameters:
    ///   - type: The elements' type.
    ///   - key: The field's name.
    /// - Returns: The elements.
    /// - Throws: `RecordError` for an absent field, a null, or an element of another type.
    internal func objects<Element: Decodable>(_ type: Element.Type, _ key: String) throws
        -> [Element]
    {
        let codingKey = RecordKey(stringValue: key)
        guard container.contains(codingKey) else {
            throw RecordError(field: key, problem: .missingField)
        }
        if try container.decodeNil(forKey: codingKey) {
            throw RecordError(field: key, problem: .nullValue)
        }
        var array: any UnkeyedDecodingContainer
        do {
            array = try container.nestedUnkeyedContainer(forKey: codingKey)
        } catch {
            throw RecordError(field: key, problem: .wrongType)
        }
        var elements: [Element] = []
        while !array.isAtEnd {
            let field = "\(key)[\(array.currentIndex)]"
            if try array.decodeNil() {
                throw RecordError(field: field, problem: .nullValue)
            }
            do {
                elements.append(try array.decode(type))
            } catch let error as RecordError {
                throw RecordError(field: field + "." + error.field, problem: error.problem)
            } catch {
                throw RecordError(field: field, problem: .wrongType)
            }
        }
        return elements
    }
}
