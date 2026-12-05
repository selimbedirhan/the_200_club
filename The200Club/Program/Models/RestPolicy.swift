// RestPolicy.swift
// The200Club
//
// Rest period guidelines by session type and level group.
// Source: pushup200_program.json — rest_policy
//
// Note: The rest_seconds field has a different structure for each
// session type, so we decode it as [String: RestValue] using a
// flexible value type.

import Foundation

/// Rest period guideline for a specific session type.
///
/// The `restSeconds` dictionary uses keys like "levels_1_12" or
/// "intra_set" with values that are either single integers or
/// two-element arrays [min, max].
struct RestPolicyEntry: Codable, Sendable {
    let sessionType: String
    let restSeconds: [String: RestValue]
}

/// A rest value that can be a single integer or a range (two-element array).
///
/// Examples from the JSON:
/// - `"emom_interval_seconds": 60` → single int
/// - `"levels_1_12": [120, 150]` → range
/// - `"levels_1_16": 180` → single int (nested in TEST)
/// - `"before_test": {"levels_1_16": 180, ...}` → nested dict
enum RestValue: Codable, Sendable {
    case single(Int)
    case range([Int])
    case nested([String: Int])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let intValue = try? container.decode(Int.self) {
            self = .single(intValue)
        } else if let arrayValue = try? container.decode([Int].self) {
            self = .range(arrayValue)
        } else if let dictValue = try? container.decode([String: Int].self) {
            self = .nested(dictValue)
        } else {
            throw DecodingError.typeMismatch(
                RestValue.self,
                .init(codingPath: decoder.codingPath,
                      debugDescription: "RestValue must be Int, [Int], or [String: Int]")
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .single(let v): try container.encode(v)
        case .range(let v): try container.encode(v)
        case .nested(let v): try container.encode(v)
        }
    }
}
