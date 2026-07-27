import Foundation
import SwiftData

/// Seeds the store on first launch (when empty). Also ensures a singleton
/// `AppSettingsModel` and `MiscState` exist.
enum SeedInstaller {
    static func installIfNeeded(context: ModelContext) {
        // Settings singleton.
        let settingsCount = (try? context.fetchCount(FetchDescriptor<AppSettingsModel>())) ?? 0
        if settingsCount == 0 {
            context.insert(AppSettingsModel())
        }
        // Misc singleton.
        let miscCount = (try? context.fetchCount(FetchDescriptor<MiscState>())) ?? 0
        if miscCount == 0 {
            context.insert(MiscState())
        }
        // Problems.
        let problemCount = (try? context.fetchCount(FetchDescriptor<Problem>())) ?? 0
        if problemCount == 0 {
            for p in SeedData.problems() { context.insert(p) }
        }
        // One-pagers.
        let opCount = (try? context.fetchCount(FetchDescriptor<PatternOnePager>())) ?? 0
        if opCount == 0 {
            for op in SeedData.onePagers() { context.insert(op) }
        }
        try? context.save()
    }
}
