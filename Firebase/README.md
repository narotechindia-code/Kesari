# KESARI - Firebase Integration & Architecture

**Project ID**: `kesariai`  
**Database URL**: `https://kesariai-default-rtdb.asia-southeast1.firebasedatabase.app`  
**Developer**: NaroTech India (https://narotech.in)

---

## Architecture Overview

KESARI utilizes **Firebase Realtime Database (RTDB)** paired with **Firebase Anonymous Authentication**.

This architecture guarantees:
1. Instant frictionless app startup (no mandatory sign-in forms).
2. Data isolation per authenticated user ID (`/users/{uid}`).
3. Automatic cross-device synchronization and off-line persistence.

---

## Database Structure Schema

```json
{
  "users": {
    "{uid}": {
      "profile": {
        "name": "User Name",
        "username": "user123",
        "age": "25",
        "state": "Maharashtra",
        "country": "India",
        "nickname": "Kesari User",
        "occupation": "Software Engineer",
        "moreAboutMe": "Interested in AI & technology"
      },
      "settings": {
        "themeMode": "system",
        "accentColor": 4283215696,
        "language": "Hindi",
        "thinkingMode": "Medium",
        "emojiUsage": true,
        "aiCharacter": "Helpful Expert",
        "pushNotifications": true,
        "locationEnabled": false,
        "lastSynced": 1722900000000
      },
      "chats": {
        "{chatId}": {
          "id": "{chatId}",
          "title": "Chat Title",
          "isPinned": false,
          "isArchived": false,
          "isTemporary": false,
          "createdAt": 1722900000000,
          "updatedAt": 1722900000000,
          "lastMessage": "Summary of last response..."
        }
      },
      "messages": {
        "{chatId}": {
          "{messageId}": {
            "id": "{messageId}",
            "chatId": "{chatId}",
            "sender": "user", // "user" | "ai"
            "content": "Message body text",
            "timestamp": 1722900000000,
            "citations": [],
            "attachments": []
          }
        }
      }
    }
  }
}
```

---

## Database Indexing & Performance Rules

The rules file [database.rules.json](./database.rules.json) indexes key query fields for fast lookups:
- `updatedAt`: Orders recent conversations efficiently.
- `isPinned`: Allows fast client filtering of pinned chats.
- `isArchived`: Separates archived conversations from the main home view.
- `timestamp`: Orders chat messages chronologically.

---

## Deployment & Setup

1. Make sure `google-services.json` is placed in `Credentials/google-services.json`.
2. In Firebase Console (`kesariai`), enable **Anonymous Authentication** under Authentication -> Sign-in method.
3. Import `database.rules.json` under Realtime Database -> Rules.
