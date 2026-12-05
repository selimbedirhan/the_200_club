// UITestHelpers.swift
// The200ClubUITests
//
// Shared launch helpers and flow utilities for XCUITests.

import XCTest

enum UITestHelpers {

    /// Launches a fresh isolated in-memory app instance for deterministic UI tests.
    @MainActor
    static func launchFreshApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-inmemory"]
        app.launch()
        return app
    }

    /// Walks through the 4-step onboarding flow with the given baseline max.
    @MainActor
    static func completeOnboarding(app: XCUIApplication, maxPushups: String = "22") {
        let nextButton = app.buttons[AccessibilityID.Onboarding.nextButton]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 5))
        nextButton.tap() // Page 1 (Welcome) -> Page 2 (Ability)

        let maxField = app.textFields[AccessibilityID.Onboarding.maxInputField]
        XCTAssertTrue(maxField.waitForExistence(timeout: 3))
        maxField.tap()
        maxField.typeText(maxPushups)

        nextButton.tap() // Page 2 -> Page 3 (Schedule)
        nextButton.tap() // Page 3 -> Page 4 (Reminder)

        let getStarted = app.buttons[AccessibilityID.Onboarding.getStartedButton]
        XCTAssertTrue(getStarted.waitForExistence(timeout: 3))
        getStarted.tap()
    }
}
