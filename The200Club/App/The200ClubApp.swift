// The200ClubApp.swift
// The200Club
//
// Application entry point.
// Loads the program definition at launch, configures the SwiftData
// container, resolves the theme, and routes to either Onboarding
// or the main tab view.

import SwiftUI
import SwiftData
import os

@main
struct The200ClubApp: App {

    private static let logger = Logger(
        subsystem: "com.the200club.app",
        category: "App"
    )

    /// The loaded program definition, shared with all views.
    /// If loading fails, the app shows an error state.
    @State private var programLoadResult: Result<ProgramDefinition, Error>?

    /// The SwiftData model container.
    private let modelContainer: ModelContainer

    init() {
        do {
            if ProcessInfo.processInfo.arguments.contains("--uitesting-inmemory") {
                modelContainer = try DataContainer.createForTesting()
            } else {
                modelContainer = try DataContainer.create()
            }
        } catch {
            Self.logger.error("Failed to create data container: \(error)")
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch programLoadResult {
                case .none:
                    ProgressView()
                        .task { loadProgram() }

                case .success(let program):
                    RootView(program: program)

                case .failure(let error):
                    ProgramLoadErrorView(error: error) {
                        loadProgram()
                    }
                }
            }
        }
        .modelContainer(modelContainer)
    }

    private func loadProgram() {
        do {
            let program = try ProgramLoader.loadBundledProgram()
            programLoadResult = .success(program)
        } catch {
            Self.logger.error("Failed to load program: \(error)")
            programLoadResult = .failure(error)
        }
    }
}

// MARK: - Root View

/// Resolves the theme and routes to Onboarding or Main based on profile state.
struct RootView: View {

    let program: ProgramDefinition

    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @State private var coordinator: AppCoordinator?

    var body: some View {
        Group {
            if let coordinator {
                Group {
                    if coordinator.showOnboarding {
                        OnboardingView()
                    } else {
                        MainTabView()
                    }
                }
                .environment(coordinator)
                .appTheme(coordinator.resolvedTheme(for: colorScheme))
                .preferredColorScheme(coordinator.preferredColorScheme())
                .environment(\.locale, coordinator.resolvedLocale)
            } else {
                ProgressView()
            }
        }
        .onAppear {
            if coordinator == nil {
                coordinator = AppCoordinator(
                    program: program,
                    modelContext: modelContext
                )
            }
        }
    }
}

// MARK: - Error View

struct ProgramLoadErrorView: View {
    let error: Error
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.red)

            Text(Strings.Error.programLoadTitle)
                .font(.title2.bold())

            Text(error.localizedDescription)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(Strings.Common.retry, action: retry)
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
