import SwiftUI

@main struct QuemSouEuApp: App {
    @StateObject private var progress = ProgressStore()

    init() {
        // The catalog has thousands of characters: decode it in the background while Home is on screen.
        Task.detached(priority: .userInitiated) { _ = KnowledgeStore.shared }
    }

    var body: some Scene { WindowGroup { RootView().environmentObject(progress).dsHighContrastRoot().privacyShield() } }
}
