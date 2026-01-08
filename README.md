# 📱 iMessage Timeline

A native macOS app built with SwiftUI that transforms your iMessage history into a beautiful, browsable timeline.

![macOS](https://img.shields.io/badge/macOS-13.0+-blue)
![Swift](https://img.shields.io/badge/Swift-5.9+-orange)
![SwiftUI](https://img.shields.io/badge/SwiftUI-4.0+-purple)

## ✨ Features

- **Month-by-Month Navigation** — Browse your messages organized into monthly sections with a date carousel
- **Conversation Cards** — View messages grouped by conversation in horizontally scrollable cards
- **Attachment Support** — Displays images and media inline with your messages
- **Native Performance** — Built entirely with SwiftUI and reads directly from the iMessage SQLite database
- **Visual Timeline** — Clean chat bubble UI differentiating sent vs received messages

## 🛠 Tech Stack

- **SwiftUI** — Modern declarative UI framework
- **SQLite** (via [SQLite.swift](https://github.com/stephencelis/SQLite.swift)) — Direct database access to `chat.db`
- **macOS Native** — Designed specifically for Mac

## 📋 Requirements

- macOS 13.0+
- Xcode 15+
- Full Disk Access permission (to read the Messages database)

## 🚀 Getting Started

1. Clone the repository
   ```bash
   git clone https://github.com/CodisRedding/iMessageTimeline.git
   cd iMessageTimeline
   ```

2. Copy your `chat.db` from `~/Library/Messages/` to `LocalData/`
   ```bash
   mkdir -p LocalData
   cp ~/Library/Messages/chat.db LocalData/
   ```

3. (Optional) Copy attachments to view media
   ```bash
   cp -R ~/Library/Messages/Attachments LocalData/
   ```

4. Open `iMessageTimeline.xcodeproj` in Xcode

5. Build and run (⌘R)

## ⚠️ Privacy Note

This app reads your local iMessage database. **No data is transmitted externally** — everything stays on your machine.

## 📄 License

MIT License — see [LICENSE](LICENSE) for details.
