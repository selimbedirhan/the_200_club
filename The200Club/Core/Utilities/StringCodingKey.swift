// StringCodingKey.swift
// The200Club
//
// A generic string-based CodingKey for decoding JSON keys that
// cannot be expressed as Swift identifiers (e.g., digit-prefixed
// keys like "8_to_14") or dynamic/unusual key names.
//
// Used by structs that need custom init(from:) decoders.

import Foundation

/// A CodingKey backed by an arbitrary string.
///
/// Use this when JSON keys cannot be represented as Swift enum cases
/// (e.g., keys starting with digits or keys with unusual casing).
///
/// Example:
/// ```swift
/// let container = try decoder.container(keyedBy: StringCodingKey.self)
/// let value = try container.decode(String.self, forKey: StringCodingKey("8_to_14"))
/// ```
struct StringCodingKey: CodingKey, Sendable {
    let stringValue: String
    var intValue: Int? { nil }

    init(_ string: String) {
        self.stringValue = string
    }

    init?(stringValue: String) {
        self.stringValue = stringValue
    }

    init?(intValue: Int) {
        return nil
    }
}
