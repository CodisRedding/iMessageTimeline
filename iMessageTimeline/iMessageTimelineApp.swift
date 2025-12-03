import SwiftUI
import Contacts

@main
struct iMessageTimelineApp: App {
    init() {
        // Request Contacts access once at launch
        CNContactStore().requestAccess(for: .contacts) { granted, error in
            if granted {
                print("Contacts access granted")
            } else {
                print("Contacts access denied: \(error?.localizedDescription ?? "unknown")")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
