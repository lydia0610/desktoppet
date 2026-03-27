import SwiftUI
import SwiftData

@main
struct DesktopPetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    let container = try! ModelContainer(for: PetTask.self)

    var body: some Scene {
        MenuBarExtra("🐱", systemImage: "pawprint.fill") {
            MenuBarView()
                .modelContainer(container)
                .onAppear {
                    Task { @MainActor in
                        TaskManager.shared.configure(with: container.mainContext)
                    }
                }
        }
        .menuBarExtraStyle(.window)
    }
}
