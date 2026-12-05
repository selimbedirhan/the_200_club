// WorkoutViewModel.swift
// The200Club
//
// Manages active workout state:
//   - Resolves the session from the user's level, cycle, and program JSON
//   - Materializes blocks/sets using WorkoutMaterializer
//   - Tracks warmup, active sets, actual reps, rest timer, and completion
//   - Persists append-only WorkoutLog with CompletedBlock details

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Execution phase within a workout session.
enum WorkoutStage: Equatable {
    case warmup
    case active
    case resting
    case summary
}

/// A concrete warm-up exercise formatted for display.
struct WarmupDisplayItem: Identifiable, Equatable {
    let id: Int
    let title: String
    let detail: String
}

/// A concrete set row generated from a materialized WorkoutBlock.
struct ActiveWorkoutSet: Identifiable, Equatable {
    let id: UUID
    let blockIndex: Int
    let setNumberInBlock: Int
    let totalSetsInBlock: Int
    let exerciseId: String
    let exerciseName: String
    let setScheme: SetScheme
    let targetReps: Int
    let holdSeconds: Int?
    let rirTarget: Int
    let restSeconds: Int
    let tempoText: String
    let isPushupExercise: Bool
}

@MainActor
@Observable
final class WorkoutViewModel: Identifiable {

    let id = UUID()

    // MARK: - Plan & Reference Data

    let plan: WorkoutPlan
    let warmup: WarmupDefinition?
    let warmupItems: [WarmupDisplayItem]
    let readiness: ReadinessResult?

    private(set) var sets: [ActiveWorkoutSet] = []
    private(set) var stage: WorkoutStage = .warmup
    private(set) var currentSetIndex: Int = 0
    private(set) var actualRepsBySet: [UUID: Int] = [:]
    private(set) var completedSetIds: Set<UUID> = []
    private(set) var skippedSetIds: Set<UUID> = []

    // MARK: - Rest Timer State

    private(set) var restRemainingSeconds: Int = 0
    private(set) var restTotalSeconds: Int = 0
    private var restTimerTask: Task<Void, Never>?

    // MARK: - Summary Inputs

    var sessionRPE: Double = 7.0
    var notes: String = ""
    var currentRepsInput: Int = 0

    // MARK: - Timing

    let startedAt: Date
    private(set) var finishedAt: Date?
    private(set) var isSaved: Bool = false

    // MARK: - Dependencies

    private let coordinator: AppCoordinator
    private let settings: AppSettings

    var keepScreenOnDuringWorkout: Bool {
        settings.keepScreenOnDuringWorkout
    }

    // MARK: - Init

    init(coordinator: AppCoordinator, readiness: ReadinessResult? = nil, sessionOverride: SessionDefinition? = nil) {
        self.coordinator = coordinator
        self.readiness = readiness
        self.startedAt = Date()
        self.settings = coordinator.settingsRepository.getOrCreateSettings()

        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )
        let programLevel = LevelCalculator.programLevel(
            forLevel: profile.currentLevel,
            in: coordinator.program
        ) ?? coordinator.program.levels[0]

        let selectedSession = sessionOverride ?? coordinator.workoutScheduler.resolveWorkoutSession(for: profile)

        let combinedMultiplier = profile.activeVolumeMultiplier * (readiness?.volumeMultiplier ?? 1.0)
        let minRIROverride = profile.isInDeload ? programLevel.recoveryRule.autoregulatedDeload.minRir : nil

        let materializerInput = MaterializerInput(
            currentMax: profile.currentMax,
            volumeMultiplier: max(0.5, combinedMultiplier),
            volumeOffsetPercent: profile.stagnationOffsetPercent,
            minRIROverride: minRIROverride,
            programVersion: coordinator.program.version
        )

        let materialized = WorkoutMaterializer.materialize(
            session: selectedSession,
            with: materializerInput
        )
        self.plan = materialized
        let resolvedWarmup = coordinator.program.warmups.first { $0.id == materialized.warmupId }
        self.warmup = resolvedWarmup
        self.warmupItems = Self.buildWarmupItems(
            from: resolvedWarmup,
            currentMax: profile.currentMax,
            catalog: coordinator.program.exerciseCatalog
        )

        self.sets = Self.flattenSets(
            from: materialized,
            catalog: coordinator.program.exerciseCatalog
        )

        // If there's no warmup defined or empty, jump directly to active
        if self.warmupItems.isEmpty {
            self.stage = self.sets.isEmpty ? .summary : .active
        }

        if let first = self.sets.first {
            self.currentRepsInput = first.targetReps
        }
    }

    // MARK: - Warm-Up Formatting

    private static func buildWarmupItems(
        from warmup: WarmupDefinition?,
        currentMax: Int,
        catalog: [ExerciseCatalogEntry]
    ) -> [WarmupDisplayItem] {
        guard let warmup else { return [] }
        let catalogMap = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0.name) })

        return warmup.items.enumerated().map { idx, item in
            let rawCode = item.exercise ?? item.exerciseId ?? "WARM_UP"
            let title = formatWarmupTitle(rawCode: rawCode, catalogName: catalogMap[rawCode])
            let detail = formatWarmupDetail(item, currentMax: currentMax)
            return WarmupDisplayItem(id: idx, title: title, detail: detail)
        }
    }

    /// Converts uppercase JSON codes (e.g., `EASY_MARCH_OR_STEP`) into clean
    /// Title Case names (first letter of each word capitalized).
    static func formatWarmupTitle(rawCode: String, catalogName: String? = nil) -> String {
        let knownNames: [String: String] = [
            "EASY_MARCH_OR_STEP": "Easy March Or Step",
            "ARM_CIRCLES": "Arm Circles",
            "WRIST_CIRCLES_AND_ROCKS": "Wrist Circles And Rocks",
            "THORACIC_ROTATION": "Thoracic Rotation",
            "SCAP_PUSHUP": "Scapular Push-Up",
            "PLANK_FRONT": "Front Plank",
            "BAND_PULL_APART": "Band Pull-Apart",
            "RAMP_SET": "Ramp Set"
        ]

        if let known = knownNames[rawCode] {
            return known
        }
        if let catalogName {
            return titleCaseWords(catalogName)
        }
        let spaced = rawCode.replacingOccurrences(of: "_", with: " ")
        return titleCaseWords(spaced)
    }

    private static func titleCaseWords(_ text: String) -> String {
        text.split(separator: " ")
            .map { word in
                let lower = word.lowercased()
                guard let first = lower.first else { return "" }
                return first.uppercased() + lower.dropFirst()
            }
            .joined(separator: " ")
    }

    private static func formatWarmupDetail(_ item: WarmupItem, currentMax: Int) -> String {
        if let duration = item.durationSeconds {
            return "\(duration)s"
        }
        if let hold = item.holdSeconds {
            return Strings.Extra.holdSecondsText(hold)
        }
        if let eachSide = item.repsEachSide {
            return Strings.Extra.perSideText(eachSide)
        }
        if let reps = item.reps {
            if let sets = item.sets, sets > 1 {
                return "\(sets) × \(Strings.Workout.repsCount(reps))"
            }
            return Strings.Workout.repsCount(reps)
        }
        if let percents = item.percentsOfCurrentMax, !percents.isEmpty {
            let minR = item.minReps ?? 1
            let maxR = item.maxReps ?? Int.max
            let repTargets = percents.map { pct in
                max(minR, min(maxR, Int(floor(pct * Double(max(0, currentMax))))))
            }
            let joined = repTargets.map { "\($0)" }.joined(separator: " / ")
            var result = "\(joined) \(Strings.Extra.repsUnit)"
            if let rest = item.restSeconds {
                result += " · \(Strings.Workout.restSeconds(rest))"
            }
            return result
        }
        if let percent = item.percentOfCurrentMax {
            let minR = item.minReps ?? 1
            let maxR = item.maxReps ?? Int.max
            let target = max(minR, min(maxR, Int(floor(percent * Double(max(0, currentMax))))))
            if let sets = item.sets, sets > 1 {
                return "\(sets) × \(Strings.Workout.repsCount(target))"
            }
            return Strings.Workout.repsCount(target)
        }
        return ""
    }

    // MARK: - Block Flattening

    private static func flattenSets(
        from plan: WorkoutPlan,
        catalog: [ExerciseCatalogEntry]
    ) -> [ActiveWorkoutSet] {
        var result: [ActiveWorkoutSet] = []
        let catalogMap = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })

        for (blockIdx, block) in plan.blocks.enumerated() {
            let entry = catalogMap[block.exerciseId]
            let exerciseName = formatWarmupTitle(
                rawCode: block.exerciseId,
                catalogName: entry?.name
            )
            let isPushup = entry?.category == .primary ||
                           entry?.category == .regression ||
                           entry?.category == .variation ||
                           block.exerciseId.hasPrefix("PU_")

            let targetReps = block.targetReps ?? block.repCap ?? 1
            let tempoText = formatTempo(block.tempo)

            for setIdx in 1...max(1, block.sets) {
                result.append(ActiveWorkoutSet(
                    id: UUID(),
                    blockIndex: blockIdx,
                    setNumberInBlock: setIdx,
                    totalSetsInBlock: block.sets,
                    exerciseId: block.exerciseId,
                    exerciseName: exerciseName,
                    setScheme: block.setScheme,
                    targetReps: targetReps,
                    holdSeconds: block.holdSeconds,
                    rirTarget: block.rirTarget,
                    restSeconds: block.restSeconds,
                    tempoText: tempoText,
                    isPushupExercise: isPushup
                ))
            }
        }

        return result
    }

    private static func formatTempo(_ tempo: BlockTempo) -> String {
        switch tempo.mode {
        case .natural:
            return Strings.Extra.naturalTempo
        case .controlled:
            let d = tempo.downS ?? 2
            let b = tempo.bottomS ?? 0
            let u = tempo.upS ?? 1
            let t = tempo.topS ?? 0
            return "\(d)-\(b)-\(u)-\(t)"
        case .cadence:
            if let spr = tempo.secondsPerRep {
                return String(format: "%.1fs/rep", spr)
            }
            return Strings.Extra.cadenceTempo
        }
    }

    // MARK: - Current State Helpers

    var currentSet: ActiveWorkoutSet? {
        guard currentSetIndex < sets.count else { return nil }
        return sets[currentSetIndex]
    }

    var completedCount: Int {
        completedSetIds.count
    }

    var totalRepsCompleted: Int {
        sets.reduce(0) { sum, set in
            sum + (actualRepsBySet[set.id] ?? 0)
        }
    }

    var totalPushupRepsCompleted: Int {
        sets.filter(\.isPushupExercise).reduce(0) { sum, set in
            sum + (actualRepsBySet[set.id] ?? 0)
        }
    }

    var progressFraction: Double {
        guard !sets.isEmpty else { return 1.0 }
        let done = completedSetIds.count + skippedSetIds.count
        return Double(done) / Double(sets.count)
    }

    var elapsedDurationFormatted: String {
        let end = finishedAt ?? Date()
        let seconds = max(0, Int(end.timeIntervalSince(startedAt)))
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }

    func state(for set: ActiveWorkoutSet) -> SetState {
        if completedSetIds.contains(set.id) {
            return .completed(actualReps: actualRepsBySet[set.id] ?? set.targetReps)
        }
        if skippedSetIds.contains(set.id) {
            return .skipped
        }
        if currentSet?.id == set.id && (stage == .active || stage == .resting) {
            return .current
        }
        return .upcoming
    }

    // MARK: - Actions

    func beginMainWork() {
        triggerHaptic(.medium)
        stage = sets.isEmpty ? .summary : .active
        if let current = currentSet {
            currentRepsInput = current.targetReps
        }
    }

    func completeCurrentSet() {
        guard let set = currentSet else { return }
        actualRepsBySet[set.id] = max(0, currentRepsInput)
        completedSetIds.insert(set.id)
        triggerHaptic(.success)
        advanceAfterSet(restSeconds: set.restSeconds)
    }

    func skipCurrentSet() {
        guard let set = currentSet else { return }
        actualRepsBySet[set.id] = 0
        skippedSetIds.insert(set.id)
        triggerHaptic(.light)
        advanceAfterSet(restSeconds: 0)
    }

    func skipRest() {
        stopRestTimer()
        stage = currentSetIndex < sets.count ? .active : .summary
        if let next = currentSet {
            currentRepsInput = next.targetReps
        }
    }

    func finishWorkoutEarly() {
        stopRestTimer()
        finishedAt = Date()
        stage = .summary
    }

    private func advanceAfterSet(restSeconds: Int) {
        let nextIndex = currentSetIndex + 1
        if nextIndex >= sets.count {
            stopRestTimer()
            finishedAt = Date()
            stage = .summary
            return
        }

        currentSetIndex = nextIndex
        if let next = currentSet {
            currentRepsInput = next.targetReps
        }

        if settings.showRestTimer && settings.autoStartRestTimer && restSeconds > 0 {
            startRestTimer(seconds: restSeconds)
        } else {
            stage = .active
        }
    }

    // MARK: - Rest Timer

    private func startRestTimer(seconds: Int) {
        stopRestTimer()
        restTotalSeconds = seconds
        restRemainingSeconds = seconds
        stage = .resting

        restTimerTask = Task { @MainActor [weak self] in
            while let self, self.restRemainingSeconds > 0, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                self.restRemainingSeconds -= 1
            }
            guard let self, !Task.isCancelled else { return }
            self.triggerHaptic(.warning)
            self.stage = .active
        }
    }

    func stopRestTimer() {
        restTimerTask?.cancel()
        restTimerTask = nil
    }

    // MARK: - Save Workout

    func saveWorkout() {
        guard !isSaved else { return }
        let completedTime = finishedAt ?? Date()
        let profile = coordinator.profileRepository.getOrCreateProfile(
            programVersion: coordinator.program.version
        )

        let log = WorkoutLog(
            sessionId: plan.sessionId,
            sessionName: plan.sessionName,
            sessionType: plan.sessionType.rawValue,
            levelAtTime: profile.currentLevel,
            currentMaxAtTime: profile.currentMax,
            startedAt: startedAt,
            completedAt: completedTime,
            totalPushupReps: totalPushupRepsCompleted,
            totalReps: totalRepsCompleted,
            sessionRPE: sessionRPE,
            volumeMultiplier: profile.activeVolumeMultiplier,
            wasDeload: profile.isInDeload,
            wasPostTest: false,
            notes: notes,
            programVersion: plan.programVersion
        )

        // Build CompletedBlock details
        var completedBlocks: [CompletedBlock] = []
        for (idx, block) in plan.blocks.enumerated() {
            let blockSets = sets.filter { $0.blockIndex == idx }
            let reps = blockSets.map { actualRepsBySet[$0.id] ?? 0 }
            let doneCount = blockSets.filter { completedSetIds.contains($0.id) }.count

            completedBlocks.append(CompletedBlock(
                exerciseId: block.exerciseId,
                setScheme: block.setScheme.rawValue,
                prescribedSets: block.sets,
                completedSets: doneCount,
                prescribedReps: block.targetReps ?? block.repCap,
                actualReps: reps,
                rirTarget: block.rirTarget,
                estimatedRIR: nil,
                restSeconds: block.restSeconds,
                loadPercentBW: block.load?.startPercentBw,
                notes: nil
            ))
        }
        log.setCompletedBlocks(completedBlocks)

        coordinator.workoutRepository.save(log)
        isSaved = true
        triggerHaptic(.success)

        // Smart suppression: update notifications now that today's workout is done
        Task {
            await coordinator.syncNotifications()
        }
    }

    // MARK: - Haptics

    private enum HapticStyle {
        case light, medium, success, warning
    }

    private func triggerHaptic(_ style: HapticStyle) {
        guard settings.hapticsEnabled else { return }
        #if canImport(UIKit)
        switch style {
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
        #endif
    }
}
