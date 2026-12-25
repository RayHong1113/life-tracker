# LifeTracker

## About the Project

LifeTracker is a cross-platform personal time-tracking and activity analytics application built with Flutter using an MVVM architecture. Developed iteratively from an offline-first prototype into a modular productivity system, it enables users to record daily activities on an interactive 24-hour timeline, organize logs with customizable categories and labels, analyze time distribution across multiple periods, and synchronize data securely across devices.

## Screenshots

| Calendar Timeline | Statistics Overview | Settings |
| :---: | :---: | :---: |
| ![Calendar Timeline](docs/screenshots/calendar.jpg) | ![Statistics Overview](docs/screenshots/statistics.jpg) | ![Settings](docs/screenshots/settings.jpg) |

| Manage Categories | Manage Labels | Excluded Days |
| :---: | :---: | :---: |
| ![Manage Categories](docs/screenshots/manage_categories.jpg) | ![Manage Labels](docs/screenshots/manage_labels.jpg) | ![Excluded Days](docs/screenshots/excluded_days.jpg) |

## User Stories

- As a new user, I want to log and edit daily activities on an interactive 24-hour timeline, so that I can accurately track how I spend my time.
- As a user seeking personalization, I want to customize activity categories with icons, colors, and sort order as well as attach multiple emoji labels to each log, so that I can classify my routines in a way that fits my personal workflow.
- As a user looking for insights into my habits, I want to visualize my logged time with donut charts and progress bars across different periods, so that I can analyze my time distribution and long-term trends.
- As a user who occasionally forgets to log days, I want to mark untracked or forgotten dates as excluded days in Settings, so that my daily average metrics accurately reflect tracked days rather than being diluted by missing days.
- As an offline user, I want offline-first local storage combined with cloud synchronization and JSON backup/restore, so that my activity history remains accessible without an internet connection and stays backed up across devices.
- As a developer, I want a modular codebase with clean separation of models, providers, services, utilities, and automated unit tests, so that the application is easy to maintain, verify, and extend.

## Technology Stack

- **Language**: Dart (`^3.11.5`)
- **UI Framework**: Flutter (Material 3)
- **Architecture**: MVVM (Model-View-ViewModel)
- **State Management**: Provider (`ChangeNotifier`)
- **Local Database**: SQLite (`sqflite`)
- **Cloud Sync & Authentication**: Firebase (Firebase Auth, Cloud Firestore), Supabase (`supabase_flutter`), and Google Sign-In
- **Data Visualization**: `fl_chart`
- **Backup & File Utilities**: `path_provider`, `file_picker`, and `share_plus`
- **Testing Framework**: `flutter_test`
- **Version Control**: Git and GitHub

## Installation

### Option 1: Running from Source

1. Ensure the Flutter SDK (Dart `^3.11.5`) is installed and configured: `flutter doctor`
2. Clone the repository: `git clone https://github.com/RayHong1113/life-tracker.git`
3. Navigate to the project directory: `cd life-tracker`
4. Install the required dependencies: `flutter pub get`
5. Run the application on a connected device or emulator: `flutter run`
6. Run the unit tests: `flutter test`

### Option 2: Building a Release Package (Android APK)

1. Follow steps 1–4 from *Running from Source*.
2. Build the release APK: `flutter build apk --release`
3. Locate the generated installer at `build/app/outputs/flutter-apk/app-release.apk`.
4. Install the APK on your Android device and launch **Life Tracker**.

## Author

Ray Hong
