import Foundation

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

extension Date {
    /// chat.db date column is in NANOSECONDS since 2001-01-01
    init(iMessageDate: Int64) {
        let secondsSince2001 = Double(iMessageDate) / 1_000_000_000.0
        self.init(timeIntervalSinceReferenceDate: secondsSince2001)
    }
}
