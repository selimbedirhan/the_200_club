// ManualTestUITests.swift
// The200ClubUITests

import XCTest

final class ManualTestUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testManualMaxTestRecordsScoreAndReturnsHome() {
        let app = UITestHelpers.launchFreshApp()
        UITestHelpers.completeOnboarding(app: app, maxPushups: "18")

        let testButton = app.buttons[AccessibilityID.Home.testMyMaxButton]
        XCTAssertTrue(testButton.waitForExistence(timeout: 5))
        testButton.tap()

        // Instructions -> Continue
        let continueBtn = app.buttons[AccessibilityID.Test.continueButton]
        XCTAssertTrue(continueBtn.waitForExistence(timeout: 3))
        continueBtn.tap()

        // Ramp-up -> Start Max Attempt
        let startAttempt = app.buttons[AccessibilityID.Test.startAttemptButton]
        if startAttempt.waitForExistence(timeout: 3) {
            startAttempt.tap()
        }

        // Enter new max crossing a 5-rep milestone (18 -> 23 crosses 20)
        let repsField = app.textFields[AccessibilityID.Test.repsInputField]
        XCTAssertTrue(repsField.waitForExistence(timeout: 3))
        repsField.tap()
        repsField.typeText("23")

        let submitBtn = app.buttons[AccessibilityID.Test.submitButton]
        XCTAssertTrue(submitBtn.isEnabled)
        submitBtn.tap()

        // Dismiss milestone celebration if displayed
        let doneBtn = app.buttons[AccessibilityID.Test.doneButton]
        if !doneBtn.waitForExistence(timeout: 2) {
            // MilestoneView Continue button
            app.buttons.firstMatch.tap()
        }

        XCTAssertTrue(doneBtn.waitForExistence(timeout: 5))
        doneBtn.tap()

        XCTAssertTrue(testButton.waitForExistence(timeout: 4))
    }
}
