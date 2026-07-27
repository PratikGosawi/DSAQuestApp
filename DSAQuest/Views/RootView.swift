import SwiftUI
import SwiftData

/// Root tab container. Applies the manual theme override.
struct RootView: View {
    @Query private var settingsList: [AppSettingsModel]

    private var theme: ThemePreference { settingsList.first?.theme ?? .system }

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "square.grid.2x2.fill") }
            PatternsView()
                .tabItem { Label("Patterns", systemImage: "puzzlepiece.fill") }
            MasteryGridView()
                .tabItem { Label("Mastery", systemImage: "chart.bar.doc.horizontal.fill") }
            AchievementsView()
                .tabItem { Label("Achievements", systemImage: "trophy.fill") }
        }
        .tint(AppTheme.brandSage)
        .preferredColorScheme(colorScheme)
    }

    private var colorScheme: ColorScheme? {
        switch theme {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}
