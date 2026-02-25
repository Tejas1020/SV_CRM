# 🏡 SV Incorporation Real Estate CRM

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)

A comprehensive, cutting-edge Customer Relationship Management (CRM) solution built entirely in **Flutter**, specifically tailored for real estate professionals. The SV Incorporation Real Estate CRM streamlines lead management, automates workflows, and provides a beautiful, responsive interface across all devices.

---

## ✨ Features

- **📱 Beautiful Cross-Platform UI**: Built with Flutter, utilizing Google Fonts and custom typography for a modern, premium look and feel.
- **🔐 Secure Authentication & Backend**: Powered by **Supabase** for robust user management, real-time database syncing, and secure data storage.
- **👥 Lead Management**: Track real estate leads from initial contact to closing. View and manage client interactions securely.
- **🔄 Facebook Lead Integration**: Background synchronization (using `workmanager` and `sqflite`) to automatically fetch and process Facebook leads directly into your CRM.
- **📊 Data Exporting**: Easily export your leads and deal data to Excel (`excel`, `open_file`) to share with your team or import into other tools.
- **🔔 Smart Notifications**: Stay on top of your tasks with local notifications and timezone-aware reminders (`flutter_local_notifications`, `timezone`).
- **💬 Direct Collaboration**: Integrated WhatsApp functionality via `url_launcher` allows you to message clients with a single tap.

---

## 🛠️ Technology Stack

- **Framework**: [Flutter](https://flutter.dev/) (SDK ^3.9.2)
- **Backend & Database**: [Supabase](https://supabase.com/)
- **State Management**: [Provider](https://pub.dev/packages/provider)
- **Local Storage**: `shared_preferences` & `sqflite`
- **Background Tasks**: `workmanager`
- **Export System**: `excel`, `universal_html`, `open_file`

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (version 3.9.2 or higher)
- [Dart SDK](https://dart.dev/get-dart)
- A Supabase Project (with URL & Anon Key)

### Installation

1. **Clone the repository**

   ```bash
   git clone https://github.com/Tejas1020/SV_CRM.git
   cd SV_CRM
   ```

2. **Install Dependencies**

   ```bash
   flutter pub get
   ```

3. **Configure Environment Variables**
   Set up your Supabase project keys in the appropriate configuration files.

4. **Run the App**
   ```bash
   flutter run
   ```

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome! Feel free to check the [issues page](https://github.com/Tejas1020/SV_CRM/issues).

---

## 📝 License

This project is proprietary and confidential to SV Incorporation. Unauthorized copying of this file, via any medium, is strictly prohibited.
