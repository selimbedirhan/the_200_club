// AdaptiveAlgorithm.swift
// The200Club
//
// The adaptive algorithm definition from the program JSON.
// This describes the STRUCTURE of the algorithm (inputs, rules, precedence).
// The actual IMPLEMENTATION lives in the Domain layer (Core/Domain).
//
// Source: pushup200_program.json — adaptive_algorithm
// Rules R01–R17 are evaluated in precedence order; first match wins.
// Safety rules (R01–R05) always take priority.

import Foundation

/// Complete definition of the adaptive training algorithm.
///
/// This is the program's decision-making specification. The domain engine
/// implements these rules as typed Swift conditions, using this data
/// for documentation and traceability.
struct AdaptiveAlgorithm: Codable, Sendable {
    /// Names of all input variables the algorithm requires.
    let inputs: [String]

    /// Possible decision outputs.
    let outputs: [String]

    /// Fields that can be modified by a rule's modifiers.
    let modifierFields: [String]

    /// Computed intermediate values used by rules.
    let derived: [DerivedValue]

    /// Order in which rules are evaluated (first match wins).
    let precedenceOrder: [String]

    /// The 17 adaptive rules.
    let rules: [AdaptiveRule]

    /// What happens when no rule matches.
    let defaultDecision: DefaultDecision

    /// Reference to the regression logic.
    let regressionRuleRef: String

    /// Human-readable description of regression logic.
    let regressionLogic: String

    /// Narrative descriptions of how common scenarios are handled.
    let cases: [String: String]
}

// MARK: - Derived Values

/// A computed intermediate value used by the adaptive rules.
///
/// Example: completion_ratio = planned > 0 ? completed / planned : 1
struct DerivedValue: Codable, Sendable {
    let id: String
    let expr: String
}

// MARK: - Adaptive Rule

/// One of the 17 priority-ordered adaptive rules.
///
/// Each rule has a condition (`when`), a decision to make, and optional
/// modifiers that adjust the training state. The `when` field is a
/// pseudocode string — the actual logic is implemented in Swift.
struct AdaptiveRule: Codable, Sendable {
    /// Rule identifier (R01 through R17).
    let id: String

    /// Pseudocode condition. Implemented as typed Swift conditions in
    /// the domain engine; this string serves as documentation.
    let when: String

    /// The decision to make if this rule matches.
    let decision: AdaptiveDecision

    /// State modifications to apply along with the decision.
    let modifiers: [String: ModifierValue]
}

/// A modifier value that can be a number, string, or boolean.
///
/// The JSON uses mixed types for modifier values (e.g., `volume_multiplier`
/// is a Double, `remove_painful_variation` is a Bool, `note` is a String).
enum ModifierValue: Codable, Sendable, Equatable {
    case int(Int)
    case double(Double)
    case bool(Bool)
    case string(String)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        // IMPORTANT: Bool must be decoded BEFORE Int because JSONDecoder
        // can silently decode JSON true/false as Int 1/0.
        if let boolValue = try? container.decode(Bool.self) {
            self = .bool(boolValue)
        } else if let intValue = try? container.decode(Int.self) {
            self = .int(intValue)
        } else if let doubleValue = try? container.decode(Double.self) {
            self = .double(doubleValue)
        } else if let stringValue = try? container.decode(String.self) {
            self = .string(stringValue)
        } else {
            throw DecodingError.typeMismatch(
                ModifierValue.self,
                .init(codingPath: decoder.codingPath,
                      debugDescription: "ModifierValue must be Int, Double, Bool, or String")
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v): try container.encode(v)
        case .string(let v): try container.encode(v)
        }
    }

    /// Convenience accessor for numeric values.
    var doubleValue: Double? {
        switch self {
        case .int(let v): return Double(v)
        case .double(let v): return v
        default: return nil
        }
    }

    /// Convenience accessor for integer values.
    var intValue: Int? {
        switch self {
        case .int(let v): return v
        case .double(let v): return Int(exactly: v)
        default: return nil
        }
    }

    /// Convenience accessor for boolean values.
    var boolValue: Bool? {
        if case .bool(let v) = self { return v }
        return nil
    }

    /// Convenience accessor for string values.
    var stringValue: String? {
        if case .string(let v) = self { return v }
        return nil
    }
}

// MARK: - Default Decision

/// The fallback decision when no adaptive rule matches.
struct DefaultDecision: Codable, Sendable {
    let decision: AdaptiveDecision
    let modifiers: [String: ModifierValue]
}
