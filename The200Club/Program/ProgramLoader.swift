// ProgramLoader.swift
// The200Club
//
// Loads and decodes the bundled program JSON into a ProgramDefinition.
//
// The JSON file is bundled as an app resource and decoded at launch.
// At 439KB this is fast enough for synchronous loading — no async needed.
//
// Design decisions:
// - The program JSON is treated as immutable reference data
// - It is NOT stored in SwiftData (it's a bundled resource)
// - The program version is recorded in workout logs for traceability
// - Future program updates ship as new app versions with migration support

import Foundation
import os

/// Loads program definitions from bundled JSON resources.
///
/// Usage:
/// ```swift
/// let program = try ProgramLoader.loadBundledProgram()
/// ```
enum ProgramLoader {

    private static let logger = Logger(
        subsystem: "com.the200club.app",
        category: "ProgramLoader"
    )

    // MARK: - Public API

    /// Loads and decodes the bundled push-up program JSON.
    ///
    /// - Returns: A fully decoded `ProgramDefinition`.
    /// - Throws: `ProgramLoadError` if the file is missing or cannot be decoded.
    static func loadBundledProgram() throws -> ProgramDefinition {
        try loadProgram(named: "pushup200_program", in: .main)
    }

    /// Loads and decodes a program JSON from a specific bundle.
    ///
    /// This overload exists primarily for unit testing, where the JSON
    /// may be in a test bundle rather than the main bundle.
    ///
    /// - Parameters:
    ///   - name: The JSON file name without extension.
    ///   - bundle: The bundle containing the JSON file.
    /// - Returns: A fully decoded `ProgramDefinition`.
    /// - Throws: `ProgramLoadError` if the file is missing or cannot be decoded.
    static func loadProgram(named name: String, in bundle: Bundle) throws -> ProgramDefinition {
        logger.info("Loading program '\(name)' from bundle '\(bundle.bundleIdentifier ?? "unknown")'")

        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            logger.error("Program file '\(name).json' not found in bundle")
            throw ProgramLoadError.fileNotFound(name: name)
        }

        return try loadProgram(from: url)
    }

    /// Loads and decodes a program JSON from a file URL.
    ///
    /// - Parameter url: File URL pointing to the program JSON.
    /// - Returns: A fully decoded and validated `ProgramDefinition`.
    static func loadProgram(from url: URL) throws -> ProgramDefinition {
        let name = url.deletingPathExtension().lastPathComponent
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            logger.error("Failed to read program file: \(error.localizedDescription)")
            throw ProgramLoadError.fileReadFailed(name: name, underlying: error)
        }

        logger.info("Read \(data.count) bytes from '\(name).json'")

        let program: ProgramDefinition
        do {
            program = try decode(data)
        } catch {
            logger.error("Failed to decode program: \(error)")
            throw ProgramLoadError.decodingFailed(name: name, underlying: error)
        }

        try validate(program)

        logger.info(
            "Successfully loaded program '\(program.programId)' v\(program.version) with \(program.levels.count) levels"
        )

        return program
    }

    // MARK: - Decoding

    /// Decodes raw JSON data into a ProgramDefinition.
    ///
    /// Uses `.convertFromSnakeCase` for automatic key conversion.
    /// Structs with non-standard keys (numbers, uppercase) define
    /// their own CodingKeys to override.
    private static func decode(_ data: Data) throws -> ProgramDefinition {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(ProgramDefinition.self, from: data)
    }

    // MARK: - Validation

    /// Validates structural invariants of the decoded program.
    ///
    /// These checks catch data corruption or incompatible program versions
    /// early, before the user encounters unexpected behavior.
    private static func validate(_ program: ProgramDefinition) throws {
        // Must have exactly 40 levels
        guard program.levels.count == program.levelCount else {
            throw ProgramLoadError.validationFailed(
                reason: "Expected \(program.levelCount) levels, found \(program.levels.count)"
            )
        }

        // Levels must be numbered 1–40 without gaps
        let levelNumbers = program.levels.map(\.level).sorted()
        let expectedNumbers = Array(1...program.levelCount)
        guard levelNumbers == expectedNumbers else {
            throw ProgramLoadError.validationFailed(
                reason: "Level numbers are not sequential 1–\(program.levelCount)"
            )
        }

        // Milestones must match level count
        guard program.milestones.count == program.levelCount else {
            throw ProgramLoadError.validationFailed(
                reason: "Expected \(program.levelCount) milestones, found \(program.milestones.count)"
            )
        }

        // Each level's target milestone must equal 5 × level number
        for level in program.levels {
            let expectedMilestone = 5 * level.level
            guard level.targetMilestone == expectedMilestone else {
                throw ProgramLoadError.validationFailed(
                    reason: "Level \(level.level) has target_milestone \(level.targetMilestone), "
                    + "expected \(expectedMilestone)"
                )
            }
        }

        // Max ranges must not overlap and must cover 0–199
        var previousMax = -1
        for level in program.levels.sorted(by: { $0.level < $1.level }) {
            guard level.currentMaxRange.min == previousMax + 1 else {
                throw ProgramLoadError.validationFailed(
                    reason: "Level \(level.level) max range starts at \(level.currentMaxRange.min), "
                    + "expected \(previousMax + 1)"
                )
            }
            previousMax = level.currentMaxRange.max
        }

        guard previousMax == 199 else {
            throw ProgramLoadError.validationFailed(
                reason: "Last level's max range ends at \(previousMax), expected 199"
            )
        }

        // Every level must have at least one session
        for level in program.levels {
            guard !level.sessions.isEmpty else {
                throw ProgramLoadError.validationFailed(
                    reason: "Level \(level.level) has no sessions"
                )
            }
        }

        logger.info("Program validation passed")
    }
}

// MARK: - Errors

/// Errors that can occur when loading a program definition.
enum ProgramLoadError: Error, LocalizedError {
    case fileNotFound(name: String)
    case fileReadFailed(name: String, underlying: Error)
    case decodingFailed(name: String, underlying: Error)
    case validationFailed(reason: String)

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let name):
            return "Training program file '\(name).json' was not found."
        case .fileReadFailed(let name, _):
            return "Could not read training program file '\(name).json'."
        case .decodingFailed(let name, _):
            return "Training program file '\(name).json' could not be understood."
        case .validationFailed(let reason):
            return "Training program data is invalid: \(reason)"
        }
    }
}
