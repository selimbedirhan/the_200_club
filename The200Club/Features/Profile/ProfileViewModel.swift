// ProfileViewModel.swift
// The200Club
//
// View model for the Profile screen.
// Handles display name, optional body measurements, current level/phase,
// and manual level adjustments (recorded in append-only LevelChangeLog).

import SwiftUI

@MainActor
@Observable
final class ProfileViewModel {

    // MARK: - Editable Fields

    var displayName: String = ""
    var heightCmText: String = ""
    var weightKgText: String = ""
    var selectedManualLevel: Int = 1

    // MARK: - Read-only Info

    private(set) var currentLevel: Int = 1
    private(set) var currentMax: Int = 0
    private(set) var bestMax: Int = 0
    private(set) var phaseName: String = ""
    private(set) var phaseObjective: String = ""
    private(set) var memberSince: Date = Date()
    private(set) var savedBannerVisible: Bool = false

    private let coordinator: AppCoordinator

    // MARK: - Init

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        reload()
    }

    // MARK: - Data Loading

    func reload() {
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        displayName = profile.displayName
        heightCmText = profile.heightCm.map { String(format: "%.0f", $0) } ?? ""
        weightKgText = profile.weightKg.map { String(format: "%.1f", $0) } ?? ""
        currentLevel = profile.currentLevel
        selectedManualLevel = profile.currentLevel
        currentMax = profile.currentMax
        bestMax = profile.bestMax
        memberSince = profile.createdAt

        if let phase = coordinator.program.phases.first(where: {
            currentLevel >= $0.levelsFrom && currentLevel <= $0.levelsTo
        }) {
            phaseName = Strings.Phase.name(forRawId: phase.id.rawValue)
            phaseObjective = Strings.Phase.objective(forRawId: phase.id.rawValue, fallback: phase.objective)
        }
    }

    // MARK: - Save Actions

    func saveProfile() {
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        profile.displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)

        let height = Double(heightCmText.replacingOccurrences(of: ",", with: "."))
        let weight = Double(weightKgText.replacingOccurrences(of: ",", with: "."))
        coordinator.profileRepository.updateMeasurements(
            heightCm: height,
            weightKg: weight,
            for: profile
        )

        savedBannerVisible = true
    }

    func applyManualLevelAdjustment() {
        let clamped = max(1, min(40, selectedManualLevel))
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        let oldLevel = profile.currentLevel
        guard clamped != oldLevel else { return }

        let changeLog = LevelChangeLog(
            fromLevel: oldLevel,
            toLevel: clamped,
            reason: .manualAdjustment,
            triggeredByRule: nil,
            currentMaxAtTime: profile.currentMax,
            programVersion: coordinator.program.version,
            notes: "Manual adjustment from Profile"
        )
        coordinator.levelChangeRepository.save(changeLog)

        profile.currentLevel = clamped
        profile.updatedAt = Date()
        reload()
    }
}
