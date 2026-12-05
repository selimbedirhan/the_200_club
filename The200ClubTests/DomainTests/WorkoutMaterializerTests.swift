// WorkoutMaterializerTests.swift
// The200ClubTests

import XCTest
@testable import The200Club

final class WorkoutMaterializerTests: XCTestCase {

    func testMaterializeSessionAppliesPercentRoundingAndRIRFloor() throws {
        let program = try TestHelpers.loadProgram()
        let level13 = try XCTUnwrap(LevelCalculator.programLevel(forLevel: 13, in: program))
        let session = try XCTUnwrap(level13.sessions.first(where: { $0.type != .test }))

        let input = MaterializerInput(
            currentMax: 63,
            volumeMultiplier: 0.7,
            volumeOffsetPercent: 0.02,
            minRIROverride: 4,
            programVersion: program.version
        )

        let plan = WorkoutMaterializer.materialize(session: session, with: input)

        XCTAssertEqual(plan.sessionId, session.sessionId)
        XCTAssertEqual(plan.programVersion, program.version)
        XCTAssertEqual(plan.blocks.count, session.blocks.count)

        for block in plan.blocks {
            XCTAssertGreaterThanOrEqual(block.sets, 1)
            XCTAssertGreaterThanOrEqual(block.rirTarget, 4)
        }
    }

    func testLightSessionUnaffectedByMultiplierAboveOne() {
        let block = SessionBlock(
            exerciseId: "PU_STD",
            role: .main,
            setScheme: .straight,
            sets: 4,
            reps: RepRule(
                kind: .fixed, reps: 10, percent: nil, basis: nil,
                rounding: nil, minReps: nil, maxReps: nil, targetRir: nil, capPercent: nil
            ),
            rirTarget: 3,
            restSeconds: 60,
            tempo: BlockTempo(mode: .natural, downS: nil, bottomS: nil, upS: nil, topS: nil, secondsPerRep: nil),
            cluster: nil,
            emom: nil,
            holdSeconds: nil,
            load: nil,
            cycleWeeks: nil,
            variationParam: nil
        )

        let lightSession = SessionDefinition(
            sessionId: "LIGHT_TEST",
            name: "Technique",
            type: .technique,
            intent: "Technique",
            warmupId: "WU_STANDARD",
            targetRpeRange: [5.0, 6.0],
            isLight: true,
            failurePolicy: .noFailure,
            testProtocolRef: nil,
            blocks: [block],
            estimatedMinutes: 15,
            exampleRepsAtRangeMid: [10]
        )

        let plan = WorkoutMaterializer.materialize(
            session: lightSession,
            with: MaterializerInput(
                currentMax: 30,
                volumeMultiplier: 1.5,
                volumeOffsetPercent: 0,
                minRIROverride: nil,
                programVersion: "1.0.0"
            )
        )

        XCTAssertEqual(plan.blocks.first?.sets, 4)
    }
}
