# Error Notebook - Flutter Mobile Application

A Flutter-based cross-platform mobile application for NEET aspirants to track errors, practice questions, and monitor performance.

## Project Status

This project is currently under active development. The core infrastructure and basic features have been implemented.

## Architecture

The application follows **Clean Architecture** with **MVVM pattern** using **Riverpod** for state management.

### Project Structure

```plain
lib/
├── core/                    # Core utilities, constants, theme, network
├── data/                    # Data layer (repositories, data sources, models)
├── domain/                  # Business logic (use cases, entities)
├── presentation/            # UI layer (screens, widgets, view models)
└── main.dart
```

## Features Implemented

### ✅ Completed

1. **Project Setup**
   - Flutter project initialization
   - Dependencies configuration
   - Android and iOS setup
   - Folder structure following Clean Architecture

2. **Core Infrastructure**
   - App configuration (dev/prod environments)
   - Theme system (light/dark mode)
   - Routing with GoRouter
   - API client with interceptors
   - Secure storage for tokens
   - Local database setup (Hive)

3. **Data Models**
   - User model
   - Error Log model
   - Practice Session model
   - Analytics models

4. **API Services**
   - Authentication API service
   - User Profile API service
   - Error Log API service
   - Practice Session API service
   - Analytics API service
   - File Upload API service

5. **Repositories**
   - Auth repository
   - User repository
   - Error Log repository
   - Analytics repository

6. **State Management**
   - Auth ViewModel
   - Error Log ViewModel
   - Analytics ViewModel
   - Theme provider

7. **Authentication Screens**
   - Login screen (fully implemented)
   - Registration screen (fully implemented)
   - Forgot Password screen (fully implemented)

8. **Home Screen**
   - Dashboard with statistics
   - Quick action buttons
   - Bottom navigation bar
   - Pull-to-refresh

9. **Error Log Screens**
   - Error Log List screen (basic implementation)
   - Error Log Form screen (multi-step form structure)

### 🚧 In Progress / To Be Implemented

1. **Error Log Features**
   - Complete multi-step form implementation
   - Camera integration
   - Image cropping and enhancement
   - Voice-to-text integration
   - Draft saving and sync

2. **Practice Session Features**
   - Practice session setup screen
   - Practice session screen with question display
   - Swipe navigation
   - Attempt submission
   - Session summary screen

3. **Analytics Screen**
   - Dashboard statistics display
   - Charts (pie, bar, line)
   - Performance trends
   - Chapter-wise performance

4. **Profile Screen**
   - Profile display and edit
   - Settings management
   - Dark mode toggle

5. **Offline Support**
   - Complete sync service
   - Conflict resolution
   - Queue management

6. **Additional Features**
   - Camera features (capture, crop, enhance)
   - Voice-to-text (multi-language)
   - Image optimization
   - Performance optimizations

## Getting Started

### Prerequisites

- Flutter SDK 3.16.0 or higher
- Dart 3.2.0 or higher
- Android Studio / Xcode for mobile development

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Generate code (for Retrofit, JSON serialization, etc.):
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```

4. Run the app:
   ```bash
   flutter run
   ```

## Configuration

### API Configuration

Update `lib/core/config/app_config.dart` with your API endpoints:

- Development: `http://localhost:8000/api/v1`
- Production: `https://api.errornotebook.com/api/v1`

## Dependencies

Key dependencies used in this project:

- `flutter_riverpod` - State management
- `dio` - HTTP client
- `retrofit` - Type-safe REST client
- `hive` - Local database
- `flutter_secure_storage` - Secure token storage
- `go_router` - Navigation
- `image_picker` - Camera/gallery access
- `speech_to_text` - Voice-to-text
- And more (see `pubspec.yaml`)

## Code Generation

This project uses code generation for:
- JSON serialization (`json_serializable`)
- API clients (`retrofit_generator`)
- Riverpod providers (`riverpod_generator`)

Run code generation after making changes to models or API services:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

## Development Notes

- All API calls follow the REST API User Guide specifications
- The app supports offline-first architecture
- State management uses Riverpod throughout
- Code includes comprehensive comments explaining WHAT, WHY, and implementation steps

## Next Steps

1. Complete error log form implementation with camera and voice features
2. Implement practice session screens
3. Complete analytics screen with charts
4. Implement offline sync service
5. Add comprehensive error handling and loading states
6. Write unit and widget tests

## License

[Add your license information here]
