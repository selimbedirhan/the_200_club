// MainTabView.swift
// The200Club
//
// The root view of the app after onboarding is complete.
// Contains four tabs: Home, Calendar, Progress, Profile.
// Settings is accessed from the Profile tab.

import SwiftUI

struct MainTabView: View {

    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        @Bindable var coordinator = coordinator

        TabView(selection: $coordinator.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                tab.destination()
                    .tabItem {
                        Label(tab.title, systemImage: tab.icon)
                    }
                    .tag(tab)
            }
        }
    }
}

// MARK: - Tab Destinations

private extension AppTab {
    @ViewBuilder
    func destination() -> some View {
        switch self {
        case .home:
            HomeView()
        case .calendar:
            CalendarView()
        case .progress:
            ProgressScreenView()
        case .profile:
            ProfileView()
        }
    }
}
