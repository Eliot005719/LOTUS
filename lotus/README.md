# LOTUS

**LOTUS** is a comprehensive, modern School Management System (ERP) built as a cross-platform mobile application. It is designed to facilitate seamless school management, real-time communication between students, and an organized relational data structure.

## 🚀 Tech Stack

* **Frontend:** Flutter (Dart) targeting Android, iOS, and other platforms.
* **Backend & Database:** Supabase (PostgreSQL)
* **Real-time Engine:** Supabase Realtime Subscriptions
* **Notifications:** Firebase Cloud Messaging (FCM)
* **UI/UX Dependencies:** `fl_chart` (analytics), `table_calendar` (scheduling)

## ✨ Key Features

1. **Relational Database Architecture**
   * Uses a robust relational schema connecting `PROFILES`, `CLASS_ROOMS`, `HOMEWORK`, and `NOTICES`.
   * Automatically resolves student profiles to their assigned classes and sections.

2. **Real-Time Community & Chat**
   * Features a professional, real-time communication system inspired by Discord.
   * **Direct Messaging:** Send friend requests and chat directly with peers.
   * **Servers & Channels:** Dedicated community servers containing multiple channels.
   * **Realtime Updates:** All messages and updates are powered by Supabase Realtime, requiring zero manual refreshes from the user.

3. **Enterprise-Grade Security**
   * Employs Supabase **Row Level Security (RLS)** to enforce strict privacy.
   * Direct messages are strictly restricted to the sender and receiver.
   * Server channels and content are visible only to verified server members.

4. **Modern UX/UI**
   * Optimized chat interfaces that load messages from bottom to top.
   * Dynamic profile mapping to display real names instead of raw user IDs.

## 🛠️ Getting Started

This project is a Flutter application. To run this project locally, ensure you have the Flutter SDK installed and a connected device or emulator.

1. **Clone the repository**
2. **Install Dependencies:**
   ```bash
   flutter pub get
   ```
3. **Run the App:**
   ```bash
   flutter run
   ```

### Additional Resources
- [Flutter Documentation](https://docs.flutter.dev/)
- [Supabase Documentation](https://supabase.com/docs)
