# Smart Event Check-in & Crowd Management App

Welcome to **CrowdCheck AI**, a production-ready, high-performance, offline-first Flutter application engineered for lightning-fast event registration, secure ticket scanning, and real-time crowd safety management.

---

## 🎯 Project Goal & Features
This application is designed to handle participant check-ins safely and seamlessly at high-occupancy venues. It supports continuous operations even during complete network dropouts by persistence synchronization queues.

### 🌟 Core Modules
1. **Event Setup Workspace**: Create, select, edit, and delete events with capacity constraints.
2. **Dual-Mode Check-In Hub**:
   - **QR Scanner**: Scan ticket codes with custom animated laser scanners.
   - **Manual Search & Tap**: Instant check-in search by ID, name, or quick tap.
3. **Crowd Density Dashboard**: Live circular gauges showing real-time occupancy and safety levels:
   - 🟢 **SAFE** (<60%)
   - 🟡 **MODERATE** (60-90%)
   - 🔴 **CRITICAL (FULL)** (>90%)
4. **Offline-First Sync Engine**: Simulate offline network states. Watch check-ins buffer in Hive, and automatically synchronize with conflict resolution once online.
5. **Logs & Dynamic QR Tickets**: Look up attendees, register new guests, export logs as a **CSV file**, and generate dynamic tickets on-screen.

---

## 🏗️ Clean Architecture Setup
The app follows a modern feature-based clean architecture to separate Data, Domain, and Presentation layers:

```
/lib
  /core
    /database    # HiveService storage, sync queueing, and dummy databases
    /theme       # High-fidelity Material 3 Light/Dark styling tokens
  /features
    /event       # Event models, Riverpod provider & setup screen
    /checkin     # Participant models, Riverpod provider & scanner views
    /dashboard   # Stats calculation providers & main indicator cards
    /logs        # Attendance searching, CSV exporters & profile drawers
    /main_shell  # Layout structure with bottom navigation
  /main.dart     # App bootstrap, binding setup & Riverpod scope
```

---

## 🛠️ Technology Stack & Dependencies
- **Framework**: Flutter (Material 3 enabled)
- **State Management**: [Riverpod](https://pub.dev/packages/flutter_riverpod)
- **Local Persistence**: [Hive DB](https://pub.dev/packages/hive) & [Hive Flutter](https://pub.dev/packages/hive_flutter)
- **Scanning Engine**: [Mobile Scanner](https://pub.dev/packages/mobile_scanner)
- **QR Generation**: [QR Flutter](https://pub.dev/packages/qr_flutter)
- **Logs Exporter**: [CSV](https://pub.dev/packages/csv)
- **System Services**: [Path Provider](https://pub.dev/packages/path_provider) & [Share Plus](https://pub.dev/packages/share_plus)

---

## 💡 Key Logic & Implementations

### 1. Dual-Mode Scanner & Testing Simulator
We have built both a native `MobileScanner` (camera check-ins) and a **Desk Testing Simulator** (text-input scans). Emulators can test physical scanning behaviors without cameras by typing ticket IDs such as `VIP-1001` or `REG-2001`.

### 2. Validation & Duplicate Protection
Our Riverpod check-in processor runs three validation checks on every scan:
1. **Invalid ID**: Checks if the scanned ID matches any registered guest.
2. **Duplicate Entry**: Prevent double entry if `isCheckedIn` is true, providing warning sounds and haptics.
3. **Venue Capacity Constraint**: Blocks checking in if the active event's maximum capacity has been reached.

### 3. Conflict Resolution Sync Engine
When **Offline Mode** is toggled on, check-ins are flagged as `synced: false` and appended to a `sync_queue`. Once **Online Mode** is restored, the queue runs a sequential sync process:
- Each pending item resolves its state against the local database to prevent duplicate syncing.
- Live progress is displayed during syncing.

---

## 🚀 How to Run the App

### 📋 Prerequisites
Ensure you have the Flutter SDK installed and configured on your machine.
Verify your configuration by running:
```bash
flutter --version
```

### 🏃 Step-by-Step Execution
1. **Clone or Open the Workspace**:
   Navigate to the project root directory:
   ```bash
   cd MAD_External
   ```

2. **Retrieve Dependencies**:
   Install all necessary plugins specified in `pubspec.yaml`:
   ```bash
   flutter pub get
   ```

3. **Code Analysis & Cleanliness**:
   Verify that all written code has zero errors or syntax warnings:
   ```bash
   flutter analyze
   ```

4. **Launch the Application**:
   Connect an Android/iOS emulator or native platform device, and run:
   ```bash
   flutter run
   ```

### 🧪 Pre-loaded Test Scenario
To make testing quick and easy, **CrowdCheck AI** comes preloaded with two sample events:
1. **Google I/O Extended 2026** (Max Capacity: 100)
2. **Flutter Global Summit 2026** (Max Capacity: 30)

#### Try This Demo Flow:
1. Go to **Dashboard**, toggle **Offline Mode ON**.
2. Go to **Check-In -> Manual Entry**, click any attendee in the **Quick Check-In Tap List** (e.g., *Alex Rivera*).
3. The app confirms "Check-In Success" using local Hive storage.
4. Return to **Dashboard**. Notice the **Local Sync Queue** shows `1 entry pending sync`.
5. Toggle **Offline Mode OFF**. Watch the sync queue automatically drain and synchronize.
6. Head to **Logs**, search for "Alex Rivera", tap his card to view his checked-in status and generated QR Ticket code! Click the top-right green arrow to **export attendance logs as a CSV file**!

---

## 🛡️ Validation & Error Handling
- **No App Crashes**: Complete camera error handlers prevent crashes if permissions are denied.
- **Form Validations**: Out-of-bounds capacity and name checks are fully implemented on creation screens.
- **Haptic/Vibration Feedback**: Device vibrates on duplicate alerts or overcapacity blocks to alert operators.
