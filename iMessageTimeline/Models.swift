import Foundation
import SwiftUI

struct Message: Identifiable {
    let id = UUID()
    let rowid: Int64
    let text: String?
    let isFromMe: Bool
    let date: Date
    let sender: String
    let attachmentPath: String?
    let chatID: Int64          // ← THIS IS REQUIRED
}

struct IdentifiableView<Content: View>: NSViewRepresentable {
    let content: Content
    let identifier: String

    func makeNSView(context: Context) -> NSView {
        let hostingView = NSHostingView(rootView: content)
        hostingView.identifier = NSUserInterfaceItemIdentifier(identifier)
        return hostingView
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let hostingView = nsView as? NSHostingView<Content> {
            hostingView.rootView = content
        }
    }
}

extension View {
    func identifiable(_ id: String) -> some View {
        IdentifiableView(content: self, identifier: id)
    }
}

extension Date {
    /// chat.db date column is in NANOSECONDS since 2001-01-01
    init(iMessageDate: Int64) {
        let secondsSince2001 = Double(iMessageDate) / 1_000_000_000.0
        self.init(timeIntervalSinceReferenceDate: secondsSince2001)
    }

    func isSameMonth(as other: Date) -> Bool {
        Calendar.current.isDate(self, equalTo: other, toGranularity: .month)
    }
    
    func startOfMonth() -> Date {
        Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: self))!
    }
}
