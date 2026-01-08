import SwiftUI
import AppKit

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

                // MAIN CONTINUOUS TIMELINE — single vertical scroll spanning months
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: true) {
                        LazyVStack(alignment: .center, spacing: 32, pinnedViews: []) {
                            ForEach(monthSections, id: \.id) { section in
                                MonthSectionView(section: section)
                                    .id(section.id) // anchor for scrolling to month
                            }
                        }
                        .padding(.vertical, 24)
                        .padding(.horizontal, 32)
                    }
                    .background(Color(.windowBackgroundColor))
                    .onChange(of: selectedDate) { _, newDate in
                        // Scroll to the section for the selected month
                        let monthID = newDate.startOfMonth()
                        withAnimation {
                            proxy.scrollTo(monthID, anchor: .top)
                        }
                    }
                    .onAppear {
                        // On first appear, scroll to newest month
                        if let newest = monthDates.first {
                            DispatchQueue.main.async {
                                withAnimation {
                                    proxy.scrollTo(newest, anchor: .top)
                                }
                            }
                        }
                    }
                }
            }
        }
        .onAppear {
            messages = MessagesDB.shared.loadAllMessages()
                .sorted { $0.date < $1.date }
            if let latest = messages.last?.date {
                selectedDate = latest.startOfMonth()
            }
        }
        .navigationTitle("iMessage Timeline 1.1.0")
    }

    // MARK: - Derived data

    // All distinct month starts, newest first (matches carousel expectation)
    private var monthDates: [Date] {
        let dates = Set(messages.map { $0.date.startOfMonth() })
        return dates.sorted(by: >)
    }

    // Build month sections across all messages, newest month first
    private var monthSections: [MonthSection] {
        // Group messages by month start date
        let groupedByMonth = Dictionary(grouping: messages) { (msg: Message) in
            msg.date.startOfMonth()
        }

        // Sort months newest first
        let sortedMonths = groupedByMonth.keys.sorted(by: >)

        // For each month, optionally group by chatID into conversation blocks
        return sortedMonths.map { monthStart in
            let monthMessages = groupedByMonth[monthStart]!.sorted { $0.date < $1.date }

            // Build conversation blocks per chatID in chronological message order
            var blocks: [ConversationBlock] = []
            var current = ConversationBlock()
            for msg in monthMessages {
                if current.chatID != msg.chatID && !current.messages.isEmpty {
                    blocks.append(current)
                    current = ConversationBlock()
                }
                current.chatID = msg.chatID
                current.messages.append(msg)
            }
            if !current.messages.isEmpty { blocks.append(current) }

            return MonthSection(id: monthStart, monthStart: monthStart, blocks: blocks)
        }
    }
}

// MARK: - Month Section

struct MonthSection: Identifiable {
    // Use the month start Date as a stable id for ScrollViewReader
    let id: Date
    let monthStart: Date
    let blocks: [ConversationBlock]
}

struct MonthSectionView: View {
    let section: MonthSection

    var body: some View {
        VStack(spacing: 18) {
            // Month header
            HStack {
                Text(section.monthStart, format: .dateTime.month(.wide).year())
                    .font(.largeTitle.bold())
                    .foregroundColor(.primary)
                Spacer()
            }
            .padding(.horizontal, 8)

            // Horizontal scroll of conversation blocks for this month
            ScrollView(.horizontal, showsIndicators: true) {
                LazyHStack(spacing: 32) {
                    ForEach(section.blocks, id: \.id) { block in
                        ConversationBlockCard(block: block)
                            .identifiable(block.id.uuidString)
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(8)
    }
}

// MARK: - Conversation Block (Card without its own vertical ScrollView)

struct ConversationBlock: Identifiable {
    let id = UUID()
    var chatID: Int64 = 0
    var messages: [Message] = []
}

struct ConversationBlockCard: View {
    let block: ConversationBlock

    var body: some View {
        VStack(spacing: 18) {
            Text(conversationTitle(for: block))
                .font(.title2.bold())
                .foregroundColor(.primary)

            // Messages in this conversation for the month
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
        .padding(28)
        .frame(width: 500)  // Preserve your card width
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

// MARK: - THE BEAUTIFUL DATE CAROUSEL (unchanged)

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
            .onChange(of: selectedDate) { _, newDate in
                withAnimation {
                    proxy.scrollTo(newDate, anchor: .center)
                }
            }
        }
    }
}
