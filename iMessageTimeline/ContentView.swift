import SwiftUI

struct ContentView: View {
    @State private var messages: [Message] = []
    @State private var selectedDate = Date()

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // FIXED DATE CAROUSEL — always visible
                DateCarousel(selectedDate: $selectedDate, allDates: monthDates)
                    .frame(height: 100)
                    .background(.ultraThinMaterial)
                    .padding(.top, 8)

                // MAIN TIMELINE — fills all remaining space
                ScrollView(.horizontal, showsIndicators: true) {
                    LazyHStack(spacing: 32) {  // ← PERFECT: tight but breathing room
                        ForEach(conversationBlocks(), id: \.id) { block in
                            ConversationBlockView(block: block)
                                .identifiable(block.id.uuidString)
                        }
                    }
                    .padding(32)  // ← tight padding
                }
                .background(Color(.windowBackgroundColor))
            }
        }
//        .ignoresSafeArea(edges: .top)
        .onAppear {
            messages = MessagesDB.shared.loadAllMessages()
                .sorted { $0.date < $1.date }
            if let latest = messages.last?.date {
                selectedDate = latest.startOfMonth()
            }
        }
        .onChange(of: selectedDate) { _, newDate in
            scrollToDate(newDate)
        }
        .navigationTitle("iMessage Timeline 1.1.0")
    }

    private var monthDates: [Date] {
        let dates = Set(messages.map { $0.date.startOfMonth() })
        return dates.sorted(by: >)  // ← CHANGE < TO > (newest first)
    }

    private func scrollToDate(_ date: Date) {
        let targetMonth = Calendar.current.dateComponents([.year, .month], from: date)

        guard let targetBlock = conversationBlocks().first(where: { block in
            block.messages.contains { msg in
                let msgComponents = Calendar.current.dateComponents([.year, .month], from: msg.date)
                return msgComponents == targetMonth
            }
        }) else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            guard let scrollView = NSApp.keyWindow?.contentView?
                    .subviews.compactMap({ $0 as? NSScrollView }).first,
                  let targetView = scrollView.documentView?.subviews
                    .first(where: { $0.identifier?.rawValue == targetBlock.id.uuidString })
            else { return }

            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.6
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                scrollView.scrollToVisible(targetView.frame.insetBy(dx: -100, dy: -100))
            }
        }
    }

    private func conversationBlocks() -> [ConversationBlock] {
        let targetMonth = Calendar.current.dateComponents([.year, .month], from: selectedDate)
        
        let filteredMessages = messages.filter { msg in
            let msgMonth = Calendar.current.dateComponents([.year, .month], from: msg.date)
            return msgMonth == targetMonth
        }
        
        var blocks: [ConversationBlock] = []
        var current = ConversationBlock()
        
        for msg in filteredMessages {
            if current.chatID != msg.chatID && !current.messages.isEmpty {
                blocks.append(current)
                current = ConversationBlock()
            }
            current.chatID = msg.chatID
            current.messages.append(msg)
        }
        if !current.messages.isEmpty { blocks.append(current) }
        return blocks
    }
}

// MARK: - THE BEAUTIFUL DATE CAROUSEL
struct DateCarousel: View {
    @Binding var selectedDate: Date
    let allDates: [Date]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 24) {
                    ForEach(allDates, id: \.self) { date in
                        VStack(spacing: 4) {
                            Text(date, format: .dateTime.year())
                                .font(.title2.bold())
                                .foregroundColor(.primary)

                            Text(date, format: .dateTime.month(.wide))
                                .font(.title3)
                                .foregroundColor(selectedDate.isSameMonth(as: date) ? .accentColor : .secondary)
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(selectedDate.isSameMonth(as: date) ? Color.accentColor.opacity(0.2) : Color.clear)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                                )
                        )
                        .onTapGesture {
                            withAnimation { selectedDate = date }
                        }
                        .id(date)  // This enables scrolling to it
                    }
                }
                .padding(.horizontal)
            }
            .onAppear {
                // Auto-scroll to newest month on launch
                if let newest = allDates.first {  // first = newest now
                    proxy.scrollTo(newest, anchor: .center)
                }
            }
            .onChange(of: selectedDate) { newDate in
                withAnimation {
                    proxy.scrollTo(newDate, anchor: .center)
                }
            }
        }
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
            VStack(spacing: 18) {
                Text(conversationTitle(for: block))
                    .font(.title2.bold())
                    .foregroundColor(.primary)

                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 14) {
                        ForEach(block.messages) { msg in
                            HStack {
                                if msg.isFromMe { Spacer(minLength: 50) }

                                VStack(alignment: msg.isFromMe ? .trailing : .leading, spacing: 6) {
                                    if let path = msg.attachmentPath,
                                       let img = NSImage(contentsOfFile: path) {
                                        Image(nsImage: img)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(maxWidth: 320)
                                            .cornerRadius(12)
                                    }

                                    if let text = msg.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                                       !text.isEmpty {
                                        Text(text)
                                            .padding(14)
                                            .background(msg.isFromMe ? Color.blue : Color.gray.opacity(0.9))
                                            .foregroundColor(.white)
                                            .cornerRadius(20)
                                            .frame(maxWidth: 360, alignment: msg.isFromMe ? .trailing : .leading)
                                    }

                                    Text(msg.date, format: .dateTime
                                        .month(.abbreviated)
                                        .day()
                                        .year()
                                        .hour()
                                        .minute())
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .opacity(0.8)
                                }

                                if !msg.isFromMe { Spacer(minLength: 50) }
                            }
                            .padding(.horizontal, 8)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .padding(28)
            .frame(width: 500)  // ← GOLDEN WIDTH — perfect balance
            .background(Color(.windowBackgroundColor).opacity(0.96))
            .cornerRadius(30)
            .shadow(radius: 10)
        }

    private func conversationTitle(for block: ConversationBlock) -> String {
        if let sender = block.messages.first(where: { !$0.isFromMe })?.sender,
           !sender.isEmpty, sender != "Unknown" {
            return sender.hasPrefix("+") || sender.allSatisfy({ $0.isNumber || $0 == "+" })
                ? formatPhoneNumber(sender)
                : sender
        }
        return "Unknown Chat"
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
