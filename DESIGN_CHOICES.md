# Design Choices, Challenges & Future Improvements

## 1. Design Choices

### Architecture & State Management (`flutter_bloc` + `get_it`)
- **BLoC Separation**: State is split cleanly into three domain-focused BLoCs:
  - `AuthBloc`: Manages Firebase + Google Sign-In session lifecycle (`AuthInitial`, `AuthLoading`, `AuthAuthenticated`, `AuthUnauthenticated`).
  - `FeedbackFlowBloc`: Holds the multi-screen draft state across User Details, Bug Description, and Media Collection, handling scoped-storage archival and atomic SQLite persistence on submission.
  - `ExportBloc`: Manages feedback history retrieval, biometric/device-credential verification, and CSV export.
- **Dependency Injection (`get_it`)**: All singletons (`DatabaseService`, `ScopedStorageService`, `BiometricService`, `DeviceInfoService`, `CsvExportService`, `AuthService`) and BLoC factories are wired in `lib/core/di/service_locator.dart`. This keeps UI widgets completely decoupled from platform plugins and enables fast unit/widget testing with mocks and in-memory SQLite.

### Local SQL Persistence (`sqflite`)
- Rather than storing flat JSON blobs, `DatabaseService` defines a normalized relational schema with foreign keys (`PRAGMA foreign_keys = ON`):
  - `submitters` (name, email, contact, created_at)
  - `feedback_entries` (references `submitters`, stores owner info, bug title, severity, description, device info)
  - `media_attachments` (references `feedback_entries` with `ON DELETE CASCADE`, stores MediaStore URI, display path, MIME type, and size)
- Submissions execute inside a single SQLite `transaction` so partial writes cannot occur.

### Scoped Storage (`MediaStore.Downloads`)
- Android 10+ (API 29+) restricts direct external file writes unless using Scoped Storage.
- Instead of relying on broad legacy permissions (`MANAGE_EXTERNAL_STORAGE`), `MainActivity.kt` exposes a dedicated `MethodChannel` (`com.example.user_feedback_app/scoped_storage`) that writes directly to `MediaStore.Downloads.EXTERNAL_CONTENT_URI` using `IS_PENDING` atomic writes under:
  - `Downloads/UserFeedback/Media/` for images/videos
  - `Downloads/UserFeedback/Exports/` for exported CSV files
- On Android 9 and below (API <= 28), it falls back to `Environment.DIRECTORY_DOWNLOADS` + `MediaScannerConnection.scanFile`, requesting `WRITE_EXTERNAL_STORAGE` only on `maxSdkVersion="28"`.

### Biometric & Device Credential Export Gate
- `BiometricService` uses `local_auth` with `biometricOnly: false` and `FlutterFragmentActivity` in `MainActivity.kt`, allowing the device owner to verify identity via fingerprint/biometrics or device PIN/pattern/password before `CsvExportService` encodes and writes the 5-column CSV (`Device Owner`, `User Details`, `Bug/Issue`, `User Device`, `Description and Media Links`).

### UI/UX & Motion
- Inspired by minimal Mobbin-style product flows: high-contrast slate ink on an off-white canvas (`#F7F8FA`), crisp 1px borders (`#E2E8F0`), indigo accents (`#4F46E5`), animated step progress bars, tactile press scaling (`AnimatedPressable`), staggered entrance transitions (`FadeSlideIn`), and an animated 4-second auto-redirect countdown on the Thank You screen.

---

## 2. Challenges Faced

1. **Android Scoped Storage Across API Levels**:
   - Writing files into the user-visible `Downloads` directory without `MANAGE_EXTERNAL_STORAGE` behaves differently on Android 10+ (`MediaStore.Downloads` with `RELATIVE_PATH`) vs. Android 9 and below (`File` + `MediaScannerConnection`). Implementing a dedicated native Kotlin bridge with `IS_PENDING` state handling solved this cleanly without needing elevated storage permissions.
2. **Biometric Authentication Activity Requirement**:
   - `local_auth` on Android requires `FlutterFragmentActivity` instead of the default `FlutterActivity`. Updating `MainActivity.kt` early prevented runtime `PlatformException(no_fragment_activity)` failures.
3. **API Evolution in Newer Plugin Majors (`google_sign_in` 7.x, `local_auth` 3.x, `csv` 8.x)**:
   - Major updates introduced breaking API changes (e.g., `GoogleSignIn.instance.initialize()` + `authenticate()` in `google_sign_in` 7.2.0, named boolean flags in `local_auth` 3.0.2, and `csv.encode(rows)` in `csv` 8.0.2). Inspecting the package interfaces directly ensured clean alignment with the latest Flutter 3.41 / Dart 3.11 ecosystem.
4. **Android Gradle, Kotlin Metadata & Windows Cross-Drive Builds**:
   - `firebase-auth` pulled in transitive Android artifacts compiled with Kotlin 2.4 metadata, requiring an upgrade of `org.jetbrains.kotlin.android` to `2.3.20` and migrating `kotlinOptions` to the `kotlin { compilerOptions { jvmTarget } }` DSL.
   - `permission_handler_android` 14.1.1 targeted AGP 9.x syntax incompatible with AGP 8.11.1, so legacy API <= 28 storage permissions were moved directly into `MainActivity.kt` via `ActivityCompat`.
   - On Windows when the Pub cache resides on `C:` and the workspace on `D:`, Kotlin incremental compilation failed with cross-root errors and the default 8 GB Gradle JVM heap hit paging-file commit limits; configuring `kotlin.incremental=false`, `kotlin.compiler.execution.strategy=in-process`, `org.gradle.workers.max=2`, and `-Xmx1536m` in `android/gradle.properties` resolved both cleanly.

---

## 3. Potential Improvements With More Time

1. **Inline Video Playback & Full-Screen Media Lightbox**:
   - Add `video_player` thumbnails and an interactive zoomable lightbox for attached screenshots and screen recordings inside both the Media Collection screen and the Export inspection sheet.
2. **Cloud Sync & Background Upload Queue**:
   - Optionally sync collected SQLite entries and media attachments to Firebase Firestore / Cloud Storage (or a team webhook like Linear/Jira/Slack) when network connectivity returns, with WorkManager retry queues.
3. **Share Sheet & Quick Filters on Export**:
   - Add `share_plus` after biometric verification so the owner can immediately share the exported CSV via email/Slack, plus date-range and severity filters before exporting.
4. **Automated Screenshot Capture & Logcat Attachment**:
   - Offer an in-app bug-reporting overlay or shake-to-report trigger with automatic device log/memory snapshot attachment.
5. **Localization & Adaptive Tablet/Dark Mode Theme**:
   - Support full dark mode color tokens, responsive two-column tablet layouts, and `intl` localization for multi-region feedback collection.
