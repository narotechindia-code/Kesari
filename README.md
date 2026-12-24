# KESARI — Elite AI Chat Assistant

**Developer**: NaroTech India  
**Website**: [https://narotech.in](https://narotech.in)  
**Primary Platform**: Android (Flutter/Dart)  
**Cloudflare Worker**: `https://kesari.orencedata.workers.dev`  
**Firebase Project**: `kesariai`  

---

## 🌟 Overview

**KESARI** is a complete, production-ready AI Chat application built with Flutter using Feature-First Clean Architecture, Riverpod state management, Firebase Realtime Database synchronization, and a secure Cloudflare Worker backend proxying NVIDIA Sarvam AI, Gemini 3 Flash, and Serper Web Search.

---

## 🚀 Key Architectural Features

- **Multilingual Text AI**: Powered by NVIDIA Sarvam AI, supporting all 22 officially recognized Indian languages.
- **Vision & Document Intelligence**: Powered by Gemini 3 Flash for PDF/Word/TXT reading, OCR, charts, and image understanding.
- **Real-Time Web Search**: Toggable Serper search integration providing instant real-time search context and numerical inline citations.
- **Thinking Mode**: Customizable reasoning depth (`Fast`, `Medium`, `High`) persisted per user.
- **Zero API Key Exposure**: All AI calls are strictly routed through the Cloudflare Worker proxy (`Cloudflare/worker.js`).
- **Realtime Database Synchronization**: Synchronizes chats, pinned conversations, archived items, settings, and profile details via Firebase Realtime Database with Anonymous Auth support.
- **Material 3 Design**: Indian premium aesthetic, dynamic accent color selector, custom Zen Mode header, smooth animations, syntax-highlighted code blocks, LaTeX math rendering, and markdown support.

---

## 📁 Repository Structure

```text
Kesari/
├── android/                   # Native Android configuration & Manifest
│   └── app/
│       └── google-services.json # Wired from Credentials/google-services.json
├── assets/
│   └── icons/
│       ├── logo.png           # White background brand logo
│       └── logo.jpg
├── Cloudflare/
│   └── worker.js              # Multi-AI Cloudflare proxy worker
├── Credentials/
│   └── google-services.json   # Base Firebase Android configuration
├── Firebase/
│   ├── database.rules.json    # Realtime Database security & indexing rules
│   └── README.md              # Firebase database architecture documentation
├── lib/
│   ├── core/                  # Constants, Theme, Languages
│   ├── features/              # Home, Chat, Search, Settings, About
│   ├── models/                # Chat, Message, UserProfile, UserSettings
│   ├── providers/             # Riverpod Auth, Chat, Settings, Speech providers
│   ├── repositories/          # Chat and Settings persistence repositories
│   ├── services/              # Worker HTTP SSE, Firebase, Speech, Document picker
│   ├── widgets/               # ZenHeader, MessageBubble, SidebarDrawer, etc.
│   └── main.dart              # Application entry point
├── pubspec.yaml               # Project dependencies
└── README.md                  # Project documentation
```

---

## 🔧 Cloudflare Worker Setup

Deploy `Cloudflare/worker.js` to Cloudflare Workers with the following environment variables:
- `NVIDIA_API`: NVIDIA Build AI secret key
- `GEMINI_API`: Gemini API secret key
- `SERPER_API`: Serper Web Search secret key

URL Endpoint: `https://kesari.orencedata.workers.dev`

---

## 🔐 Firebase Setup

1. Enable **Anonymous Authentication** in the Firebase Console (`kesariai`).
2. Deploy the database rules in `Firebase/database.rules.json` to Firebase Realtime Database.
3. Ensure `Credentials/google-services.json` is located in `android/app/google-services.json`.

---

## ⚡ Compilation & Execution

```bash
# Get Flutter dependencies
flutter pub get

# Run Android build/device
flutter run -d android
```

---

*Copyright © NaroTech India. All rights reserved.*
