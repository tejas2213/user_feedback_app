# PulseFeedback — Flutter User Feedback Application

A clean, animated Flutter application for collecting structured user feedback, bug descriptions, and media evidence behind owner-authenticated Google Sign-In, persisting locally with SQLite, archiving media & CSV exports to Android **Downloads** via Scoped Storage (`MediaStore`), and gating CSV export behind **biometric / device credential authentication**.

---

## Features & 5-Screen Flow

1. **Google Login Screen** (`lib/features/auth/screens/google_login_screen.dart`)
   - Integrates **Google Sign-In + Firebase Authentication** (`google_sign_in`, `firebase_auth`).
   - Ensures only the authenticated device owner can collect and export feedback.
   - Gracefully detects missing `google-services.json` so evaluators can either add their Firebase config or preview the full workflow in Owner Preview Mode.
2. **User Details Screen** (`lib/features/feedback/screens/user_details_screen.dart`)
   - Collects reporter's **Full Name**, **Email Address**, and **Contact Number** with validation.
   - Displays the authenticated Device Owner header and an **Export** button with live SQLite entry counter.
3. **Bug Description Screen** (`lib/features/feedback/screens/bug_description_screen.dart`)
   - Captures **Severity Level** (`Low`, `Medium`, `High`, `Critical`), **Bug/Issue Title**, and **Detailed Description**.
4. **Media Collection Screen** (`lib/features/feedback/screens/media_collection_screen.dart`)
   - Attach multiple screenshots/images or videos from Gallery or Camera (`image_picker`).
   - Archives attached media into `Downloads/UserFeedback/Media/` via **Scoped Storage (`MediaStore.Downloads`)** and persists the submission atomically to **SQLite**.
5. **Thank You Screen** (`lib/features/feedback/screens/thank_you_screen.dart`)
   - Animated confirmation and summary card.
   - Automatically redirects back to **User Details Screen** after 4 seconds (or immediately via button) and resets the BLoC draft for the next entry.

---

## CSV Export & Biometric Gate

- Tapping **Export** on the User Details screen opens the Export sheet (`lib/features/export/widgets/export_bottom_sheet.dart`).
- Requires **Biometric (fingerprint/face) or Device Password/PIN** authentication via `local_auth`.
- Exports all stored feedback to `Downloads/UserFeedback/Exports/user_feedback_export_<timestamp>.csv` with the exact required columns:
  `Device Owner` | `User Details` | `Bug/Issue` | `User Device` | `Description and Media Links`

---

## Tech Stack

- **State Management**: `flutter_bloc` + `equatable`
- **Dependency Injection**: `get_it` (`lib/core/di/service_locator.dart`)
- **Local SQL Database**: `sqflite` (`lib/core/services/database_service.dart`) with normalized relational tables (`submitters`, `feedback_entries`, `media_attachments`)
- **Authentication**: `firebase_core`, `firebase_auth`, `google_sign_in`
- **Biometrics**: `local_auth` (backed by `FlutterFragmentActivity`)
- **Scoped Storage**: Native Kotlin `MediaStore.Downloads` bridge in `MainActivity.kt` + `ScopedStorageService`
- **Device Metadata & CSV**: `device_info_plus`, `csv`, `intl`

---

## Setup Instructions

1. **Install dependencies**:
   ```bash
   flutter pub get
   ```
2. **Configure Firebase (for Google Sign-In)**:
   - Create a Firebase project and enable **Google** under *Authentication → Sign-in method*.
   - Add your Android app (`com.example.user_feedback_app`) with your debug/release SHA-1 fingerprint.
   - Place `google-services.json` at `android/app/google-services.json` (already wired with `com.google.gms.google-services` in `android/app/build.gradle.kts`).
3. **Run tests**:
   ```bash
   flutter analyze
   flutter test
   ```
4. **Build / Run**:
   ```bash
   flutter run
   # or
   flutter build apk --debug
   ```

---

## Design & Reflection Document

See [DESIGN_CHOICES.md](DESIGN_CHOICES.md) for a detailed overview of architectural decisions, technical challenges faced, and potential future improvements.
