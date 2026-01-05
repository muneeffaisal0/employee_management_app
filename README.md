# Employee Management System

A comprehensive Flutter application for managing employees, attendance, tasks, and hierarchical reporting.

## Features

- **Hierarchical User Management**: Admin, Senior Manager, Manager, Employee roles
- **Attendance Tracking**: Daily check-in/check-out with regularization requests
- **Task Management**: Assign, monitor, and track task completion
- **Reporting**: Generate daily and monthly performance reports
- **Notifications**: Real-time notifications for task assignments and updates
- **Cross-Platform**: Works on Android, iOS, and Web

## Setup Instructions

### 1. Firebase Setup

1. Create a new Firebase project at https://console.firebase.google.com/
2. Enable Authentication with Email/Password provider
3. Enable Firestore Database
4. Enable Cloud Messaging (for notifications)
5. Add your Flutter app to Firebase project
6. Download `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)
7. Run `flutterfire configure` to generate `firebase_options.dart`

### 2. Dependencies

```bash
flutter pub get
```

### 3. Run the App

```bash
flutter run
```

## Project Structure

```
lib/
├── core/                    # Core utilities and configurations
│   ├── constants/          # App constants
│   ├── errors/            # Error handling
│   ├── network/           # API services
│   ├── storage/           # Local storage
│   ├── themes/            # App themes
│   └── utils/             # Utility functions
├── features/               # Feature-based modules
│   ├── auth/              # Authentication
│   ├── attendance/        # Attendance management
│   ├── tasks/             # Task management
│   ├── reports/           # Reporting
│   └── admin/             # Admin panel
├── shared/                 # Shared components
│   ├── models/            # Common data models
│   └── widgets/           # Reusable widgets
└── config/                 # App configuration
    └── routes.dart        # Navigation routes
```

## Architecture

- **State Management**: Riverpod
- **Navigation**: Go Router with role-based routing
- **Backend**: Firebase (Auth, Firestore, Cloud Messaging)
- **Architecture**: Clean Architecture with feature-based folder structure

## User Roles & Permissions

### Admin
- Full access to all features
- User management
- System configuration

### Senior Manager
- Manage Managers and their subordinates
- Approve attendance regularization
- View all subordinate reports

### Manager
- Manage direct reports
- Assign and monitor tasks
- Generate reports for team

### Employee
- Mark attendance
- View and complete assigned tasks
- Request attendance regularization

## Development

### Code Generation
```bash
flutter pub run build_runner build
```

### Testing
```bash
flutter test
```

### Linting
```bash
flutter analyze
```
