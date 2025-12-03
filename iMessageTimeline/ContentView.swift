import SwiftUI

struct ContentView: View {
    @State private var messages: [Message] = []

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 60) {
                ForEach(conversationBlocks(), id: \.id) { block in
                    ConversationBlockView(block: block)
                }
            }
            .padding(60)
        }
        .frame(minWidth: 1600, minHeight: 900)
        .onAppear {
            messages = MessagesDB.shared.loadAllMessages()
                .sorted { $0.date < $1.date }
        }
        .navigationTitle("iMessage Timeline – Real Conversations")
    }

    // MARK: - Grouping Logic
    private func conversationBlocks() -> [ConversationBlock] {
        var blocks: [ConversationBlock] = []
        var currentBlock = ConversationBlock()

        for msg in messages {
            if currentBlock.chatID != msg.chatID && !currentBlock.messages.isEmpty {
                blocks.append(currentBlock)
                currentBlock = ConversationBlock()
            }

            currentBlock.chatID = msg.chatID
            currentBlock.messages.append(msg)
        }

        if !currentBlock.messages.isEmpty {
            blocks.append(currentBlock)
        }

        return blocks
    }
}

// MARK: - Data Structure
struct ConversationBlock: Identifiable {
    let id = UUID()
    var chatID: Int64 = 0
    var messages: [Message] = []
}

struct ConversationBlockView: View {
    let block: ConversationBlock

    var body: some View {
        VStack(spacing: 20) {
            // CONTACT NAME OR FORMATTED PHONE AT TOP
            Text(conversationTitle(for: block))
                .font(.title2.bold())
                .foregroundColor(.primary)

            ScrollView(.vertical) {
                VStack(spacing: 16) {
                    ForEach(block.messages) { msg in
                        HStack {
                            if msg.isFromMe { Spacer(minLength: 100) }

                            VStack(alignment: msg.isFromMe ? .trailing : .leading, spacing: 6) {
                                // Photo
                                if let path = msg.attachmentPath,
                                   let img = NSImage(contentsOfFile: path) {
                                    Image(nsImage: img)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(maxWidth: 340)
                                        .cornerRadius(14)
                                }

                                // Text
                                if let text = msg.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                                   !text.isEmpty {
                                    Text(text)
                                        .padding(14)
                                        .background(msg.isFromMe ? Color.blue : Color.gray.opacity(0.9))
                                        .foregroundColor(.white)
                                        .cornerRadius(20)
                                        .frame(maxWidth: 420, alignment: msg.isFromMe ? .trailing : .leading)
                                }

                                // DATE & TIME
                                Text(msg.date, format: .dateTime
                                    .month(.abbreviated)
                                    .day()
                                    .year()
                                    .hour()
                                    .minute())
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .opacity(0.85)
                            }

                            if !msg.isFromMe { Spacer(minLength: 100) }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .frame(maxHeight: 750)
        }
        .padding(30)
        .frame(width: 660)
        .background(Color(.windowBackgroundColor).opacity(0.95))
        .cornerRadius(32)
        .shadow(radius: 12)
    }

    private func conversationTitle(for block: ConversationBlock) -> String {
        // First message from the other person = their identifier
        guard let identifier = block.messages.first(where: { !$0.isFromMe })?.sender,
              !identifier.isEmpty,
              identifier != "Unknown" else {
            return "Unknown Chat"
        }

        // Format phone numbers nicely
        if identifier.hasPrefix("+") || identifier.allSatisfy({ $0.isNumber || $0 == "+" }) {
            return formatPhoneNumber(identifier)
        }

        return identifier // email or name
    }

    private func formatPhoneNumber(_ number: String) -> String {
        let digits = number.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        if digits.hasPrefix("+1") && digits.count == 12 {
            let area = String(digits.dropFirst(2).prefix(3))
            let prefix = String(digits.dropFirst(5).prefix(3))
            let line = String(digits.suffix(4))
            return "(\(area)) \(prefix)-\(line)"
        }
        return digits
    }
}
