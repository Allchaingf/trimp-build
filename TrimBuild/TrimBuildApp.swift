//
//  TrimBuildApp.swift
//  TrimBuild
//
//  App entry point. Wires up app-wide state and applies the chosen theme.
//

import SwiftUI

@main
struct TrimBuildApp: App {
    @StateObject private var store = AppDataStore()
    @StateObject private var theme = ThemeManager()
    @StateObject private var notifications = NotificationManager()

    init() {
        // Transparent, themed navigation bar so pushed screens look native to the app.
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().tintColor = UIColor(hex: 0xF77B1C)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(theme)
                .environmentObject(notifications)
                .preferredColorScheme(theme.colorScheme)
        }
    }
}
