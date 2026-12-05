// WorkoutFlowUITests.swift
// The200ClubUITests

import XCTest

final class WorkoutFlowUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testStartReadinessAndCompleteWorkout() {
        let app = UITestHelpers.launchFreshApp()
        UITestHelpers.completeOnboarding(app: app, maxPushups: "18")

        let startButton = app.buttons[AccessibilityID.Home.startWorkoutButton]
        // Note: Today may be a rest day depending on day of week;
        // if Start Workout is present, exercise the full flow cleanly.
        guard startButton.waitForExistence(timeout: 4) else {
            XCTAssertTrue(app.buttons[AccessibilityID.Home.testMyMaxButton].exists)
            return
        }

        startButton.tap()

        // Readiness check-in -> Continue to Workout
        let continueToWorkout = app.buttons[AccessibilityID.Readiness.continueButton]
        XCTAssertTrue(continueToWorkout.waitForExistence(timeout: 3))
        continueToWorkout.tap()

        // Warm-up -> Begin Main Work
        let beginMainWork = app.buttons[AccessibilityID.Workout.beginMainWorkButton]
        if beginMainWork.waitForExistence(timeout: 3) {
            beginMainWork.tap()
        }

        // Complete sets until Save Workout appears (skipping rest timers)
        let saveButton = app.buttons[AccessibilityID.Workout.saveWorkoutButton]
        let completeSet = app.buttons[AccessibilityID.Workout.completeSetButton]
        let skipRest = app.buttons[AccessibilityID.Workout.skipRestButton]

        for _ in 0..<25 {
            if saveButton.exists { break }
            if completeSet.exists {
                completeSet.tap()
            } else if skipRest.exists {
                skipRest.tap()
            } else {
                _ = saveButton.waitForExistence(timeout: 1)
            }
        }

        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()

        // Back on Home
        XCTAssertTrue(app.buttons[AccessibilityID.Home.testMyMaxButton].waitForExistence(timeout: 4))
    }
}
