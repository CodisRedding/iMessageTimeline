import Foundation
import SQLite

class MessagesDB {
    static let shared = MessagesDB()
    private var db: Connection!
    
    // CHANGE THIS PATH TO WHEREVER YOUR chat.db ACTUALLY IS
    private let chatDBPath = "/Users/rocky.assad/code/iMessageTimeline/LocalData/chat.db"
    
    private init() {
        // Works when running from Xcode (DerivedData) AND when LocalData is next to .xcodeproj
        let possiblePaths = [
            // Path when running from Xcode
            "/Users/rocky.assad/code/iMessageTimeline/LocalData/chat.db",
            // Fallback: try next to current binary (for future builds)
            URL(fileURLWithPath: CommandLine.arguments[0])
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("LocalData/chat.db")
                .path
        ]

        let chatDBPath = possiblePaths.first { FileManager.default.fileExists(atPath: $0) }
            ?? "/Users/rocky.assad/code/iMessageTimeline/LocalData/chat.db"  // default

        guard FileManager.default.fileExists(atPath: chatDBPath) else {
            fatalError("chat.db not found! Put LocalData next to iMessageTimeline.xcodeproj")
        }

        let tempDB = FileManager.default.temporaryDirectory
            .appendingPathComponent("chat_temp_\(UUID().uuidString).db").path

        try! FileManager.default.copyItem(atPath: chatDBPath, toPath: tempDB)
        db = try! Connection(tempDB, readonly: false)
        try! db.execute("PRAGMA journal_mode = WAL")
    }
    
    func loadAllMessages() -> [Message] {
        var messages: [Message] = []

        let query = """
        SELECT 
            m.rowid, m.text, m.is_from_me, m.date,
            COALESCE(h.id, c.display_name, 'Unknown'),
            a.filename,
            COALESCE(cmj.chat_id, 0)
        FROM message m
        LEFT JOIN message_attachment_join maj ON m.rowid = maj.message_id
        LEFT JOIN attachment a ON maj.attachment_id = a.rowid
        LEFT JOIN handle h ON m.handle_id = h.rowid
        LEFT JOIN chat_message_join cmj ON m.rowid = cmj.message_id
        LEFT JOIN chat c ON cmj.chat_id = c.rowid
        ORDER BY m.date ASC
        """

        for row in try! db.prepare(query) {
            let filename = row[5] as? String
            let fullPath = attachmentPath(from: filename)
            let chatID = row[6] as? Int64 ?? 0

            let msg = Message(
                rowid: row[0] as! Int64,
                text: row[1] as? String,
                isFromMe: (row[2] as! Int64) == 1,
                date: Date(iMessageDate: row[3] as! Int64),
                sender: row[4] as! String,
                attachmentPath: fullPath,
                chatID: chatID
            )
            messages.append(msg)
        }
        return messages
    }
    
    private func attachmentPath(from tildePath: String?) -> String? {
        guard let tilde = tildePath else { return nil }
        let expanded = tilde.replacingOccurrences(of: "~", with: NSHomeDirectory())

        let projectDir = URL(fileURLWithPath: CommandLine.arguments[0])
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let localAttachments = projectDir
            .appendingPathComponent("LocalData")
            .appendingPathComponent("Attachments")
            .path

        let fixed = expanded.replacingOccurrences(of: "~/Library/Messages/Attachments", with: localAttachments)
        return FileManager.default.fileExists(atPath: fixed) ? fixed : nil
    }
}

