//
//  BuildTrimApp.swift
//  BuildTrim — Eave Trim
//
//  Entry point. Flow is strictly: Splash → Onboarding (first launch only)
//  → Main app. No auth, no account — everything anonymous and local.
//

import SwiftUI

@main
struct BuildTrimApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var theme = ThemeManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(theme)
                .preferredColorScheme(theme.colorScheme)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                LaunchView { withAnimation(.easeInOut(duration: 0.5)) { showSplash = false } }
                    .transition(.opacity)
            } else if !hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .overlay(toastLayer, alignment: .top)
    }

    @ViewBuilder private var toastLayer: some View {
        if let toast = store.toast {
            ToastOverlay(message: toast)
                .padding(.top, 12)
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.toast)
        }
    }
}
