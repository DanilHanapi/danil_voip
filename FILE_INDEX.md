# 📚 File Index - Danil VoIP Application

## 📂 Project Structure

```
danil_voip/
├── 📄 pubspec.yaml                    [Dependency management]
├── 📄 analysis_options.yaml           [Lint configuration]
├── 📄 README.md                       [Original README]
├── 📄 SETUP_GUIDE.md                  [🆕 Complete setup guide]
├── 📄 FITUR_APLIKASI.md               [🆕 Feature documentation]
├── 📄 RINGKASAN_DEVELOPMENT.md        [🆕 Development summary]
├── 📄 FILE_INDEX.md                   [THIS FILE]
│
├── 📁 android/                        [Android native code]
├── 📁 ios/                            [iOS native code]
├── 📁 linux/                          [Linux native code]
├── 📁 macos/                          [macOS native code]
├── 📁 windows/                        [Windows native code]
├── 📁 web/                            [Web support]
├── 📁 build/                          [Build output]
│
└── 📁 lib/
    │
    ├── 📄 main.dart                   [⭐ MAIN APPLICATION]
    │                                  [- MainScreen with bottom nav
    │                                  [- SIP UA integration
    │                                  [- State management
    │
    ├── 📄 main_v2.dart                [Backup/reference version]
    │
    ├── 📄 example_sip_message_integration.dart [🆕 Integration example]
    │
    ├── 📁 models/
    │   ├── 📄 contact.dart            [Contact data model]
    │   ├── 📄 message.dart            [Message/Chat model]
    │   └── 📄 call_record.dart        [Call history model]
    │
    ├── 📁 pages/
    │   ├── 📄 call_page.dart          [☎️ Dial & call interface]
    │   ├── 📄 chat_page.dart          [💬 Individual chat view]
    │   ├── 📄 chats_list_page.dart    [📱 Chats list view]
    │   ├── 📄 contacts_page.dart      [👥 Contacts management]
    │   └── 📄 call_history_page.dart  [📞 Call history view]
    │
    └── 📁 helpers/
        └── 📄 sip_message_helper.dart [SIP MESSAGE handler]
```

---

## 📖 Documentation Files

### 📌 **SETUP_GUIDE.md** ⭐ START HERE
- Status & analyzer report
- Feature checklist
- Installation steps
- Navigation guide
- Asterisk quick setup
- Troubleshooting

### 📌 **FITUR_APLIKASI.md**
- Detailed feature descriptions
- UI/UX design
- Project structure explanation
- SIP over WebSocket info
- Security notes
- Known issues & TODO

### 📌 **RINGKASAN_DEVELOPMENT.md**
- Development progress
- Files created/modified
- Feature breakdown
- Testing checklist
- Next steps & roadmap

### 📌 **example_sip_message_integration.dart**
- Code examples for SIP MESSAGE
- Asterisk configuration samples
- Integration instructions
- Best practices

---

## 🎯 File Descriptions

### Core Application

#### **main.dart** ⭐ (740+ lines)
**Purpose**: Main application entry point
**Contains**:
- `DanilVoIPApp`: Root widget
- `MainScreen`: StatefulWidget with bottom navigation
- `_MainScreenState`: State management for:
  - Tab navigation (0-3)
  - VoIP connection (SIP UA)
  - Contact management
  - Message history
  - Call history
  - UI page building

**Key Methods**:
- `_register()`: Connect to Asterisk
- `_makeCall()`: Initiate outgoing call
- `_hangup()`: End call
- `_sendMessage()`: Send chat message
- `_addContact()`: Add new contact
- `_buildCurrentPage()`: Route between tabs

**Implements**: `SipUaHelperListener`

---

### Models (Data Structures)

#### **contact.dart**
**Purpose**: Contact data model
**Fields**:
- `id`: Unique identifier
- `name`: Contact name
- `extension`: SIP extension number
- `avatar`: Optional avatar URL
- `lastUpdated`: Last modified timestamp

**Methods**:
- `fromJson()`: Parse from JSON
- `toJson()`: Convert to JSON

#### **message.dart**
**Purpose**: Chat message model
**Fields**:
- `id`: Message ID
- `fromExtension`: Sender extension
- `toExtension`: Recipient extension
- `text`: Message body
- `timestamp`: When sent
- `type`: Incoming/Outgoing
- `isRead`: Read status

**Enums**:
- `MessageType`: {incoming, outgoing}

#### **call_record.dart**
**Purpose**: Call history record model
**Fields**:
- `id`: Call ID
- `fromExtension`: Caller
- `toExtension`: Called number
- `type`: Incoming/Outgoing
- `status`: Calling/Connected/Ended/Failed
- `startTime`: Call start
- `endTime`: Call end
- `duration`: Call length

**Enums**:
- `CallType`: {incoming, outgoing}
- `CallStatus`: {calling, connected, ended, failed}

---

### Pages (UI Screens)

#### **call_page.dart** (☎️ Dial & Call)
**Purpose**: Numpad interface for making calls
**Features**:
- Numpad grid (0-9, *, #)
- Display panel showing typed number
- Backspace button
- Clear button
- Call button (green)
- Hangup button (red) when in call
- Call status display

**Key Methods**:
- `_addDigit()`: Append digit to display
- `_backspace()`: Remove last digit
- `_clearDisplay()`: Reset display
- `_makeCall()`: Initiate call

#### **contacts_page.dart** (👥 Contact Management)
**Purpose**: View and manage contacts
**Features**:
- Search bar with filter
- Contact list with avatars
- Quick-call button per contact
- Quick-message button per contact
- Add contact dialog
- No contacts empty state

**Key Methods**:
- `_filterContacts()`: Search functionality
- `_showAddContactDialog()`: New contact form

#### **chat_page.dart** (💬 Individual Chat)
**Purpose**: Chat conversation with single contact
**Features**:
- Message list (scrollable)
- Incoming messages (left, gray)
- Outgoing messages (right, green)
- Timestamp for each message
- Input field with send button
- Auto-scroll to latest message

**Key Methods**:
- `_sendMessage()`: Send new message
- `_scrollToBottom()`: Auto-scroll behavior
- `_formatTime()`: Display time formatting

#### **chats_list_page.dart** (📱 Chat List)
**Purpose**: View all active conversations
**Features**:
- List of chats grouped by contact
- Last message preview
- Timestamp of last message
- Avatar with contact initial
- Tap to open chat
- Today/Yesterday/Date formatting

**Key Methods**:
- `_getLastMessagePerContact()`: Group messages
- `_getContactName()`: Lookup contact name
- `_formatTime()`: Smart timestamp display

#### **call_history_page.dart** (📞 Call History)
**Purpose**: View all past calls
**Features**:
- Call list with direction indicator
- Contact name
- Call date/duration
- Incoming (green) vs Outgoing (blue) icons
- Quick-dial from history
- Empty state message

**Key Methods**:
- `_getContactName()`: Contact lookup
- `_formatDuration()`: Duration formatting
- `_getCallIcon()`: Direction indicator

---

### Helpers

#### **sip_message_helper.dart**
**Purpose**: Handle SIP MESSAGE protocol
**Contains**:
- `SIPMessageHelper`: Static helper class
  - `sendSIPMessage()`: Send message to SIP peer
- `SIPMessageRequest`: Message request model
  - `to`, `from`, `body`, `contentType`, `timestamp`

**Status**: Framework ready, awaiting full sip_ua integration

---

### Reference & Examples

#### **example_sip_message_integration.dart**
**Purpose**: Code examples and documentation
**Contains**:
- How to integrate SIP MESSAGE sending
- How to handle incoming messages
- Asterisk configuration examples
- Best practices & notes
- Non-executable documentation file

#### **main_v2.dart**
**Purpose**: Backup reference version
**Status**: Not used, kept for reference only

---

## 🔄 Data Flow

```
┌─────────────────────────────────────────────────────────────┐
│                     MainScreen (main.dart)                  │
│  ┌────────────────────────────────────────────────────────┐ │
│  │        Bottom Navigation (4 Tabs)                      │ │
│  │  ┌──────────┬──────────┬──────────┬─────────────┐     │ │
│  │  │ Chats    │ Panggil  │ Kontak   │ Riwayat    │     │ │
│  │  │ (Tab 0)  │ (Tab 1)  │ (Tab 2)  │ (Tab 3)    │     │ │
│  │  └──────────┴──────────┴──────────┴─────────────┘     │ │
│  └────────────────────────────────────────────────────────┘ │
│                            ↓                                │
│  ┌────────────────────────────────────────────────────────┐ │
│  │              Current Tab Content                        │ │
│  │  ┌─────────────────────────────────────────────────┐  │ │
│  │  │ • chats_list_page → chat_page                  │  │ │
│  │  │ • call_page (with numpad)                      │  │ │
│  │  │ • contacts_page                                │  │ │
│  │  │ • call_history_page                            │  │ │
│  │  └─────────────────────────────────────────────────┘  │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                            ↓
        ┌───────────────────────────────────┐
        │    SIP UA Helper (main.dart)       │
        │  ├─ register() → Asterisk server  │
        │  ├─ call() → Make outgoing call   │
        │  ├─ hangup() → End call           │
        │  ├─ addListener() → Get callbacks │
        │  └─ Future: sendMessage()         │
        └───────────────────────────────────┘
                            ↓
        ┌───────────────────────────────────┐
        │    Asterisk Server (WebSocket)    │
        │  ws://SERVER_IP:8088/ws           │
        │  └─ SIP/VoIP Protocol             │
        └───────────────────────────────────┘
```

---

## 📊 Statistics

| Metric | Count |
|--------|-------|
| **Dart Files** | 12 |
| **Model Classes** | 3 |
| **UI Pages** | 5 |
| **Total LOC** | ~2000+ |
| **Analyzer Errors** | 0 |
| **Analyzer Warnings** | 2 (non-critical) |

---

## 🏗️ Architecture

**Pattern**: MVC + StatefulWidget
**State Management**: Built-in `setState()`
**Data Flow**: Unidirectional (UI → State → Models)
**Navigation**: Bottom Tab Navigation

**Future**: Can be upgraded to Provider/Riverpod/Bloc for complex state management

---

## 🔌 Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| flutter | latest | UI framework |
| sip_ua | ^1.1.0 | SIP protocol |
| permission_handler | ^12.0.1 | Microphone permissions |
| shared_preferences | ^2.5.4 | Local storage |
| cupertino_icons | ^1.0.8 | iOS-style icons |
| flutter_lints | ^6.0.0 | Code quality |

---

## ✅ File Status

| File | Status | Lines |
|------|--------|-------|
| main.dart | ✅ Complete | ~740 |
| contact.dart | ✅ Complete | ~40 |
| message.dart | ✅ Complete | ~45 |
| call_record.dart | ✅ Complete | ~60 |
| call_page.dart | ✅ Complete | ~160 |
| contacts_page.dart | ✅ Complete | ~140 |
| chat_page.dart | ✅ Complete | ~120 |
| chats_list_page.dart | ✅ Complete | ~85 |
| call_history_page.dart | ✅ Complete | ~95 |
| sip_message_helper.dart | ✅ Framework | ~45 |

---

## 🚀 How to Use This Guide

1. **Start with SETUP_GUIDE.md** - Overview & quick start
2. **Read FITUR_APLIKASI.md** - Detailed feature documentation
3. **Check example_sip_message_integration.dart** - Code examples
4. **Review this FILE_INDEX.md** - Navigate between files
5. **Open relevant .dart files** - Read actual implementation

---

## 🎯 Next Steps

1. [ ] Test application with Asterisk server
2. [ ] Integrate SIP MESSAGE (see example file)
3. [ ] Add persistent storage (SQLite)
4. [ ] Implement video call support
5. [ ] Add notification handling
6. [ ] Deploy to play store

---

**Generated**: January 25, 2026
**Application**: Danil VoIP
**Status**: ✅ Ready for Development & Testing
