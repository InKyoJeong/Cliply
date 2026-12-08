import SwiftUI

@main
struct CliplyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // The UI is driven by a manually managed status item and a floating
        // panel (see AppDelegate). The App protocol needs at least one scene;
        // a never-inserted MenuBarExtra satisfies it without creating any
        // window. (An empty Settings scene showed up as a blank
        // "Cliply Settings" window on relaunch/reopen.)
        MenuBarExtra("Cliply", systemImage: "doc.on.clipboard", isInserted: .constant(false)) {
            EmptyView()
        }
    }
}
