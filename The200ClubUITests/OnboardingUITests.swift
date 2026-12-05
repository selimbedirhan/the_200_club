// OnboardingUITests.swift
// The200ClubUITests

import XCTest

final class OnboardingUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFirstLaunchOnboardingFlowReachesHome() {
        let app = UITestHelpers.launchFreshApp()

        let nextButton = app.buttons[AccessibilityID.Onboarding.nextButton]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 5))
        nextButton.tap()

        // Next should be disabled until a valid number is entered
        XCTAssertFalse(nextButton.isEnabled)

        let maxField = app.textFields[AccessibilityID.Onboarding.maxInputField]
        XCTAssertTrue(maxField.waitForExistence(timeout: 3))
        maxField.tap()
        maxField.typeText("22")

        XCTAssertTrue(nextButton.isEnabled)
        nextButton.tap()

        // Schedule -> Reminder -> Get Started
        nextButton.tap()
        let getStarted = app.buttons[AccessibilityID.Onboarding.getStartedButton]
        XCTAssertTrue(getStarted.waitForExistence(timeout: 3))
        getStarted.tap()

        // Verify Home tab or Test My Max button is visible
        let testButton = app.buttons[AccessibilityID.Home.testMyMaxButton]
        XCTAssertTrue(testButton.waitForExistence(timeout: 5))
    }
}
