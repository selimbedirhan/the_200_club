// ProgramLoaderTests.swift
// The200ClubTests
//
// Validates that pushup200_program.json decodes completely,
// preserves all 40 levels, phases, rules, and materializes every session.

import XCTest
@testable import The200Club

final class ProgramLoaderTests: XCTestCase {

    func testProgramDecodesAllLevelsPhasesAndExercises() throws {
        let program = try TestHelpers.loadProgram()

        XCTAssertEqual(program.levelCount, 40)
        XCTAssertEqual(program.levels.count, 40)
        XCTAssertEqual(program.phases.count, 6)
        XCTAssertEqual(program.milestones.count, 40)
        XCTAssertEqual(program.milestones.first, 5)
        XCTAssertEqual(program.milestones.last, 200)
        XCTAssertEqual(program.exerciseCatalog.count, 16)
        XCTAssertEqual(program.warmups.count, 3)
        XCTAssertEqual(program.adaptiveAlgorithm.rules.count, 17)
        XCTAssertNil(program.levels.last?.followingMilestone)
    }

    func testAll200SessionsMaterializeCleanly() throws {
        let program = try TestHelpers.loadProgram()
        var sessionCount = 0

        for level in program.levels {
            let midMax = (level.currentMaxRange.min + level.currentMaxRange.max) / 2
            let input = MaterializerInput(
                currentMax: midMax,
                volumeMultiplier: 1.0,
                volumeOffsetPercent: 0,
                minRIROverride: nil,
                programVersion: program.version
            )

            for session in level.sessions {
                sessionCount += 1
                let plan = WorkoutMaterializer.materialize(session: session, with: input)
                XCTAssertEqual(plan.blocks.count, session.blocks.count)
                for block in plan.blocks {
                    XCTAssertGreaterThanOrEqual(block.sets, 1)
                }
            }
        }

        XCTAssertEqual(sessionCount, 200)
    }
}
