// NotificationService.swift
// The200Club
//
// Manages local notifications using UserNotifications:
//   - Permission requests
//   - Weekly training reminders on preferred training days
//   - Smart suppression (skips today's reminder if workout already completed,
//     and pauses training reminders while push-up training is suspended)
//   - Optional rest day reminders
//   - Scheduled test day reminder
//   - One-shot milestone celebration notification (when enabled)

import Foundation
import UserNotifications
import os

// MARK: - Protocol for Testability

/// Abstraction over UNUserNotificationCenter so unit tests can mock scheduling.
protocol NotificationCenterClient: Sendable {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func currentAuthorizationStatus() async -> UNAuthorizationStatus
    func add(_ request: UNNotificationRequest) async throws
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])
    func pendingRequestIdentifiers() async -> [String]
}

/// Default live implementation backed by UNUserNotificationCenter.
struct LiveNotificationCenterClient: NotificationCenterClient {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: options)
    }

    func currentAuthorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    func add(_ request: UNNotificationRequest) async throws {
        try await UNUserNotificationCenter.current().add(request)
    }

    func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func pendingRequestIdentifiers() async -> [String] {
        let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
        return requests.map(\.identifier)
    }
}

// MARK: - Notification Service

/// Schedules and manages all local notifications for The 200 Club.
@MainActor
final class NotificationService {

    private static let logger = Logger(
        subsystem: "com.the200club.app",
        category: "Notifications"
    )

    static let identifierPrefix = "the200club."
    static let testIdentifier = "the200club.test.scheduled"

    private let center: any NotificationCenterClient

    init(center: any NotificationCenterClient = LiveNotificationCenterClient()) {
        self.center = center
    }

    // MARK: - Authorization

    /// Requests notification permission if it hasn't been determined yet.
    @discardableResult
    func requestPermissionIfNeeded(settings: AppSettings) async -> Bool {
        let status = await center.currentAuthorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            settings.notificationPermissionRequested = true
            settings.updatedAt = Date()
            do {
                return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                Self.logger.error("Notification authorization error: \(error)")
                return false
            }
        @unknown default:
            return false
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.currentAuthorizationStatus()
    }

    // MARK: - Schedule Synchronization

    /// Synchronizes all pending local notifications with current profile & settings.
    ///
    /// - Parameters:
    ///   - profile: User profile with preferred days and reminder time.
    ///   - settings: App settings controlling notification toggles.
    ///   - completedWorkoutToday: When true, suppresses today's training reminder
    ///     by scheduling today's weekday starting next week instead of repeating today.
    ///   - nextTestDate: Optional next scheduled test date.
    func syncSchedule(
        profile: UserProfile,
        settings: AppSettings,
        completedWorkoutToday: Bool,
        nextTestDate: Date?,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) async {
        await clearManagedNotifications()

        guard settings.dailyReminderEnabled else { return }

        let status = await center.currentAuthorizationStatus()
        guard status == .authorized || status == .provisional || status == .ephemeral else {
            return
        }

        // Suppress training reminders if push-ups are suspended for safety/recovery
        guard !profile.pushupsSuspended else { return }

        let hour = max(0, min(23, profile.reminderTimeMinutes / 60))
        let minute = max(0, min(59, profile.reminderTimeMinutes % 60))

        let todayCalendarWeekday = calendar.component(.weekday, from: now)
        let todayISO = todayCalendarWeekday == 1 ? 7 : todayCalendarWeekday - 1

        let trainingDays = Set(profile.preferredTrainingDays)

        // Schedule weekly training day reminders
        for isoDay in trainingDays.sorted() {
            // Smart suppression: if user already trained today, skip scheduling for today
            if completedWorkoutToday && isoDay == todayISO {
                // Schedule a one-off for next week on this weekday instead of firing today
                if let nextWeekDate = calendar.date(byAdding: .day, value: 7, to: now) {
                    var comps = calendar.dateComponents([.year, .month, .day], from: nextWeekDate)
                    comps.hour = hour
                    comps.minute = minute
                    await scheduleRequest(
                        identifier: "\(Self.identifierPrefix)workout.day\(isoDay).next",
                        title: Strings.Notification.reminderTitle,
                        body: Strings.Notification.reminderBody,
                        dateComponents: comps,
                        repeats: false
                    )
                }
                continue
            }

            let appleWeekday = Self.appleWeekday(fromISO: isoDay)
            var comps = DateComponents()
            comps.weekday = appleWeekday
            comps.hour = hour
            comps.minute = minute

            await scheduleRequest(
                identifier: "\(Self.identifierPrefix)workout.day\(isoDay)",
                title: Strings.Notification.reminderTitle,
                body: Strings.Notification.reminderBody,
                dateComponents: comps,
                repeats: true
            )
        }

        // Schedule rest day reminders on non-training days if enabled
        if settings.restDayRemindersEnabled {
            for isoDay in 1...7 where !trainingDays.contains(isoDay) {
                let appleWeekday = Self.appleWeekday(fromISO: isoDay)
                var comps = DateComponents()
                comps.weekday = appleWeekday
                comps.hour = hour
                comps.minute = minute

                await scheduleRequest(
                    identifier: "\(Self.identifierPrefix)rest.day\(isoDay)",
                    title: Strings.Notification.restDayTitle,
                    body: Strings.Notification.restDayBody,
                    dateComponents: comps,
                    repeats: true
                )
            }
        }

        // Schedule upcoming test day reminder
        if let nextTestDate {
            var testComps = calendar.dateComponents([.year, .month, .day], from: nextTestDate)
            testComps.hour = hour
            testComps.minute = minute

            if let fireDate = calendar.date(from: testComps), fireDate > now {
                await scheduleRequest(
                    identifier: Self.testIdentifier,
                    title: Strings.Notification.testReminderTitle,
                    body: Strings.Notification.testReminderBody,
                    dateComponents: testComps,
                    repeats: false
                )
            }
        }
    }

    /// Cancels all notifications managed by The 200 Club.
    func cancelAllNotifications() async {
        await clearManagedNotifications()
    }

    // MARK: - Private Helpers

    private func clearManagedNotifications() async {
        let pending = await center.pendingRequestIdentifiers()
        let managed = pending.filter { $0.hasPrefix(Self.identifierPrefix) }
        if !managed.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: managed)
        }
    }

    private func scheduleRequest(
        identifier: String,
        title: String,
        body: String,
        dateComponents: DateComponents,
        repeats: Bool
    ) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: repeats)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
        } catch {
            Self.logger.error("Failed to schedule notification \(identifier): \(error)")
        }
    }

    /// Converts ISO weekday (1=Mon..7=Sun) to Foundation Calendar weekday (1=Sun..7=Sat).
    static func appleWeekday(fromISO isoDay: Int) -> Int {
        isoDay == 7 ? 1 : isoDay + 1
    }
}
