import AppIntents
import Foundation
struct AgoraLessonIntent: AppIntent {
    static var title: LocalizedStringResource = "Start French Lesson"
    static var openAppWhenRun: Bool = true
    @MainActor func perform() async throws -> some IntentResult {
        UserDefaults.standard.set("lesson",forKey:"agoraRoute")
        return .result()
    }
}
struct AgoraConversationIntent: AppIntent {
    static var title: LocalizedStringResource = "Practice French Conversation"
    static var openAppWhenRun: Bool = true
    @MainActor func perform() async throws -> some IntentResult {
        UserDefaults.standard.set("conversation",forKey:"agoraRoute")
        return .result()
    }
}
struct AgoraReviewIntent: AppIntent {
    static var title: LocalizedStringResource = "Review French"
    static var openAppWhenRun: Bool = true
    @MainActor func perform() async throws -> some IntentResult {
        UserDefaults.standard.set("review",forKey:"agoraRoute")
        return .result()
    }
}
struct AgoraShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent:AgoraLessonIntent(),phrases:["Start French lesson in \(.applicationName)"],shortTitle:"French Lesson",systemImageName:"book")
        AppShortcut(intent:AgoraReviewIntent(),phrases:["Review French in \(.applicationName)"],shortTitle:"Review French",systemImageName:"brain.head.profile")
        AppShortcut(intent:AgoraConversationIntent(),phrases:["Practice French in \(.applicationName)"],shortTitle:"French Conversation",systemImageName:"bubble.left.and.bubble.right")
    }
}
