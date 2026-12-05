// NavigationAndSettingsUITests.swift
// The200ClubUITests

import XCTest

final class NavigationAndSettingsUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTabNavigationCalendarSettingsAndReset() {
        let app = UITestHelpers.launchFreshApp()
        UITestHelpers.completeOnboarding(app: app, maxPushups: "25")

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))

        // Tab 1: Calendar
        tabBar.buttons.element(boundBy: 1).tap()
        let nextMonth = app.buttons[AccessibilityID.Calendar.nextMonthButton]
        XCTAssertTrue(nextMonth.waitForExistence(timeout: 3))
        nextMonth.tap()
        app.buttons[AccessibilityID.Calendar.todayButton].tap()

        // Tab 2: Progress
        tabBar.buttons.element(boundBy: 2).tap()
        XCTAssertTrue(app.scrollViews.firstMatch.waitForExistence(timeout: 3))

        // Tab 3: Profile -> Settings
        tabBar.buttons.element(boundBy: 3).tap()
        let settingsBtn = app.buttons[AccessibilityID.Profile.settingsButton]
        XCTAssertTrue(settingsBtn.waitForExistence(timeout: 3))
        settingsBtn.tap()

        // Appearance segmented control exists
        let appearance = app.segmentedControls[AccessibilityID.Settings.appearancePicker]
        XCTAssertTrue(appearance.waitForExistence(timeout: 3))

        // Scroll to Reset All Data and trigger confirmation alert -> cancel
        let resetBtn = app.buttons[AccessibilityID.Settings.resetDataButton]
        app.swipeUp()
        XCTAssertTrue(resetBtn.waitForExistence(timeout: 3))
        resetBtn.tap()

        // Confirm alert appears and tap Reset Everything (destructive)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons.element(boundBy: 0).tap()

        // Should return to Onboarding
        XCTAssertTrue(app.buttons[AccessibilityID.Onboarding.nextButton].waitForExistence(timeout: 5))
    }
}
