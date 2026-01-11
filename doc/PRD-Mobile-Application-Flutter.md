# Product Requirement Document (PRD)

## Error Notebook - Mobile Application (Flutter)

**Version:** 1.0  
**Date:** 2024  
**Status:** Draft  
**Platform:** Android & iOS

---

## 1. Executive Summary

### 1.1 Product Overview

**Error Notebook Mobile App** is a Flutter-based cross-platform mobile application (Android & iOS) that enables NEET aspirants to quickly capture errors, practice questions on-the-go, and track their performance. The app is optimized for quick capture, daily revision, and mobile-first user experience.

### 1.2 Objectives

* Provide seamless error logging with camera capture and voice-to-text
* Enable offline access to saved questions
* Deliver intuitive practice sessions with swipe navigation
* Sync data in real-time with backend
* Support push notifications for revision reminders
* Ensure smooth performance on both Android and iOS

### 1.3 Target Users

* **Primary:** NEET aspirants (students) using Android or iOS devices
* **Device Requirements:**
  * Android: 6.0 (API level 23) and above
  * iOS: 12.0 and above

---

## 2. Technology Stack

### 2.1 Core Framework

* **Flutter:** 3.16.0 or higher
* **Dart:** 3.2.0 or higher
* **State Management:** Riverpod / Provider
* **Architecture:** Clean Architecture with MVVM pattern

### 2.2 Key Dependencies

**Networking:**
* `dio` - HTTP client for API calls
* `retrofit` - Type-safe REST client

**Local Storage:**
* `hive` / `sqflite` - Local database
* `shared_preferences` - Key-value storage
* `path_provider` - File system paths

**Image & Camera:**
* `image_picker` - Camera and gallery access
* `image_cropper` - Image cropping
* `cached_network_image` - Image caching

**Voice & Text:**
* `speech_to_text` - Voice-to-text conversion
* `flutter_tts` - Text-to-speech (optional)

**Offline & Sync:**
* `connectivity_plus` - Network connectivity
* `workmanager` - Background tasks

**UI Components:**
* `flutter_svg` - SVG support
* `shimmer` - Loading placeholders
* `pull_to_refresh` - Pull to refresh
* `flutter_staggered_grid_view` - Grid layouts

**PDF & Files:**
* `pdf` - PDF generation (for viewing)
* `open_file` - Open files
* `share_plus` - Share functionality


**Authentication:**
* `flutter_secure_storage` - Secure token storage
* `jwt_decoder` - JWT token parsing

**Analytics & Monitoring:**
* `sentry_flutter` - Error tracking

---

## 3. Application Architecture

### 3.1 State Management

**Riverpod Architecture:**
* **Providers:** State management and dependency injection
* **StateNotifier:** For complex state management
* **FutureProvider:** For async data fetching
* **StreamProvider:** For real-time updates

**Features:**
* Centralized state management using Riverpod providers
* Error logs state managed through StateNotifierProvider
* Repository pattern with dependency injection
* Local and remote data source abstraction
* Automatic state updates across UI components

---

## 4. Data Models

**Note:** Data models should match the backend API specifications. The app will use JSON serialization/deserialization to convert API responses to Dart objects. Models include:

* User model with profile information and statistics
* Error Log model with question, subject, chapter, mistake category, and solution details
* Practice Session model with filters, questions, and attempts
* Analytics models for dashboard statistics and performance metrics

All models support JSON encoding/decoding for API communication and local storage.

### 4.1 User Model

**Fields:**
* User ID (unique identifier)
* Username (for login)
* Name (display name)
* Mobile number (optional)
* Email (optional)
* NEET attempt year
* Preferred subjects (Biology, Physics, Chemistry)
* Account creation date
* Last login timestamp
* User statistics (total errors logged, practice sessions, average accuracy)

**Features:**
* JSON serialization/deserialization for API communication
* Local caching for offline access
* Statistics calculation from user activity

### 4.2 Error Log Model

**Fields:**
* Error log ID (unique identifier)
* Question text (optional if image provided)
* Question image URL (optional if text provided)
* Subject (Biology, Physics, Chemistry)
* Chapter name
* Mistake category (Conceptual Error, Silly Mistake, Time Management Issue, Knowledge Gap)
* Correct option (A, B, C, D)
* Mistake description (required)
* Solution explanation (optional)
* Solution file URL (image/PDF, optional)
* Attempt count (number of times practiced)
* Marked for revision flag
* Creation and update timestamps
* Soft delete flag

**Features:**
* JSON serialization/deserialization for API communication
* Support for both text and image questions
* Attempt tracking integration
* Local caching for offline access

### 4.3 Practice Session Model

**Fields:**
* Session ID (unique identifier)
* Session type (Practice or Revision)
* Filter criteria (subjects, chapters, mistake categories, attempt count filter, number of questions)
* Session status (In Progress, Completed, Abandoned)
* Current question index
* Total questions count
* List of session questions
* List of question attempts
* Start and completion timestamps
* Session summary (statistics, accuracy, weak questions)

**Features:**
* Filter-based question selection
* Progress tracking during session
* Attempt recording and validation
* Session resume capability
* Summary generation on completion
* JSON serialization for API communication
* Local caching for offline sessions

### 4.4 Analytics Model

**Fields:**
* Overview statistics (total errors, sessions, attempts, accuracy, chapters)
* Subject-wise performance (errors, attempts, correct answers, accuracy per subject)
* Mistake category distribution (count per category)
* Weak chapters list (chapters with low accuracy)
* Recent activity timestamps (last error logged, last session, last paper generated)

**Features:**
* Real-time statistics calculation
* Performance trend tracking
* Weak area identification
* JSON serialization for API communication
* Cached data for offline viewing

---

## 5. Screen Specifications

### 5.1 Authentication Screens

#### 5.1.1 Login Screen

**Purpose:** Authenticate user with username and password

**UI Components:**
* App logo and title
* Username input field
* Password input field (with show/hide toggle)
* "Login" button
* "Forgot Password?" link
* "Don't have an account? Register" link
* Loading indicator during authentication

**User Flow:**
1. User enters username and password
2. Taps "Login" button
3. System validates credentials
4. On success: Navigate to home screen
5. On failure: Show error message



**Error Handling:**
* Invalid credentials: Show error message
* Network error: Retry mechanism
* Account locked: Show appropriate message

---

#### 5.1.2 Registration Screen

**Purpose:** Create new user account

**UI Components:**
* App logo and title
* Username input field (with availability check)
* Password input field (with strength indicator)
* Confirm password field
* Name input field
* Mobile number input (optional)
* Email input (optional)
* NEET attempt year selector
* Preferred subjects selector (multi-select)
* Terms & conditions checkbox
* "Register" button
* "Already have an account? Login" link
* Loading indicator during registration

**User Flow:**
1. User fills in registration form
2. System validates all fields
3. Checks username availability
4. Taps "Register" button
5. Account created and user logged in automatically
6. Navigate to home screen



**Error Handling:**
* Username already exists: Show error
* Weak password: Show validation message
* Network error: Retry mechanism

---

#### 5.1.3 Forgot Password Screen

**Purpose:** Reset user password

**UI Components:**
* App logo and title
* Username input field
* "Send Reset Link" button
* "Back to Login" link
* Success message display

**User Flow:**
1. User enters username
2. Taps "Send Reset Link"
3. Password reset link sent to registered email
4. User receives email with reset instructions
5. Navigate to password reset screen via email link



---

### 5.2 Home Screen

**Purpose:** Dashboard with quick actions and statistics

**UI Components:**
* App bar with profile icon
* Quick stats cards:
  * Total errors logged
  * Today's practice sessions
  * Accuracy percentage
* Quick action buttons:
  * "Log Error" (camera icon)
  * "Start Practice"
  * "View Analytics"
* Recent error logs list (last 5)
* Pull-to-refresh

**Navigation:**
* Bottom navigation bar (5 tabs)


---

### 5.3 Error Logging Screens

#### 5.3.1 Error Log Entry Screen (Step-by-Step Form)

**Purpose:** Create error log entry through guided steps

**Step 1: Question Capture**
* **UI Components:**
  * Camera button (capture question)
  * Gallery button (select from gallery)
  * Text input option (manual entry)
  * Image preview (if captured/selected)
  * Image crop tool (auto-crop with manual adjustment)
  * "Next" button

**Step 2: Subject & Chapter**
* **UI Components:**
  * Subject selector (Biology, Physics, Chemistry) - Radio buttons or chips
  * Chapter input field (with autocomplete from previous entries)
  * "Next" and "Back" buttons

**Step 3: Mistake Details**
* **UI Components:**
  * Mistake category selector (4 options with detailed descriptions displayed on screen):
    * **Conceptual Error** – Incomplete or incorrect understanding of a concept.
    * **Silly Mistake** – Misreading the question, calculation errors, or selecting the wrong option.
    * **Time Management Issue** – Rushing through questions or running out of time.
    * **Knowledge Gap** – Topics that were not studied or forgotten.
  * Each category displays its description when selected or on hover/tap for better understanding
  * Correct option input (A, B, C, D)
  * Mistake description textarea
  * Voice-to-text button for description
  * "Next" and "Back" buttons

**Step 4: Solution (Optional)**
* **UI Components:**
  * Solution explanation textarea
  * Voice-to-text button
  * Solution file upload (image/PDF)
  * Camera button for solution image
  * "Save" and "Back" buttons

**Features:**
* Auto-save draft after each step
* Progress indicator (Step X of 4)
* Image enhancement (brightness, contrast)
* Voice-to-text for text fields



**Offline Support:**
* Save draft locally
* Sync when online

---

#### 5.3.2 Error Log List Screen

**Purpose:** View all error logs with filtering

**UI Components:**
* App bar with search icon and filter icon
* Filter panel (slide-up bottom sheet):
  * Subject filter (multi-select)
  * Chapter filter (multi-select with search)
  * Mistake category filter (multi-select)
  * Attempt count filter (radio buttons)
  * Date range picker
  * "Apply Filters" button
* Error log cards:
  * Question preview (text or image thumbnail)
  * Subject badge
  * Chapter name
  * Mistake category chip
  * Attempt count
  * Created date
  * Swipe actions:
    * Swipe left: Delete
    * Swipe right: Mark for revision
* Floating action button: "Add Error Log"
* Pull-to-refresh
* Infinite scroll pagination


**Offline Support:**
* Show cached error logs
* Sync indicator for pending updates

---

#### 5.3.3 Error Log Detail Screen

**Purpose:** View and edit error log details

**UI Components:**
* App bar with edit and delete icons
* Question display (text + image viewer)
* Subject and chapter badges
* Mistake category card with description
* Correct option display
* Mistake description section
* Solution section (expandable)
* Solution file viewer (if available)
* Attempt history section
* "Edit" button (bottom)
* "Delete" button (in app bar menu)

**Edit Mode:**
* All fields become editable
* Image replacement option
* "Save" and "Cancel" buttons


---

### 5.4 Practice Session Screens

#### 5.4.1 Practice Session Setup Screen

**Purpose:** Configure practice session filters and select session mode

**UI Components:**
* **Session mode selector** (Practice / Revision) - Toggle or segmented control with mode descriptions:
  * **Practice Mode (Learn):** Immediate feedback, guided learning, relaxed pace
  * **Revision Mode (Recall + Review):** Exam-like experience, solutions shown after completion
* Subject selector (multi-select chips)
* Chapter selector (multi-select with search)
* Mistake category selector (multi-select)
* Attempt count filter (radio buttons):
  * Never attempted
  * Attempted once
  * Attempted multiple times
* Number of questions slider (5-50)
* Available questions count display
* "Start Session" button (disabled if insufficient questions)
* Loading indicator during session creation

**Mode Selection:**
* User must explicitly choose between Practice and Revision mode
* Mode selection affects UI behavior and feedback timing during the session
* Clear visual distinction between the two modes

**Validation:**
* At least one filter must be selected
* Number of questions must be available
* Session mode must be selected

---

#### 5.4.2 Practice Session Screen

**Purpose:** Solve questions one at a time with mode-specific behavior

**Note:** The UI and behavior differ significantly between Practice Mode and Revision Mode. Each mode is described separately below.

---

##### 5.4.2.1 Practice Mode (Learn)

**Purpose:** Guided learning with immediate feedback and understanding focus

**UI Components:**
* App bar:
  * Question counter (e.g., "Question 5 of 20")
  * Mode indicator badge ("Practice Mode")
  * Exit button (with confirmation)
* Question display area:
  * Question text (scrollable)
  * Question image (zoomable, pinch-to-zoom)
  * Answer options (A, B, C, D) - Radio buttons
* Action buttons:
  * "Submit Answer" button
  * "Skip" button (optional)
* **Immediate Solution Reveal (after answer submission):**
  * Correct answer highlight (green)
  * User's selected answer display (highlighted if incorrect)
  * Solution explanation (expandable section)
  * Solution file/image viewer (if available)
  * "Continue" button to proceed to next question
* Notes section (always visible):
  * Textarea for learning points and notes
  * Voice-to-text button for notes
  * Auto-save notes per question
* Navigation:
  * Previous button (disabled on first question)
  * Next button (enabled after viewing solution)
  * Swipe gestures:
    * Swipe left: Next question (after solution viewed)
    * Swipe right: Previous question
* Progress indicator (linear progress bar)
* Learning points section (optional):
  * Key concepts reminder
  * Related topics suggestion

**Features:**
* **Immediate feedback:** Correct answer and solution shown right after each question
* **Relaxed, guidance-driven UI:** Focus on understanding, not speed
* **Learning-focused:** Allow time for notes and reflection
* **No timer:** Optional elapsed time display (not enforced)
* **Auto-save progress:** Save answer, notes, and solution view status
* **Answer submission confirmation:** Confirm before revealing solution
* **Solution display:** Always shown immediately after answer submission

**User Flow:**
1. User reads question
2. User selects answer option
3. User taps "Submit Answer"
4. Solution is immediately revealed with correct answer, explanation, and solution file
5. User can add notes and learning points
6. User taps "Continue" to proceed to next question
7. Repeat until all questions completed

**Offline Support:**
* Cache session data
* Queue attempts for sync
* Save notes locally

---

##### 5.4.2.2 Revision Mode (Recall + Review)

**Purpose:** Exam-like practice with solutions revealed only after session completion

**UI Components:**
* App bar:
  * Question counter (e.g., "Question 5 of 20")
  * Mode indicator badge ("Revision Mode")
  * **Timer display** (elapsed time, mandatory)
  * Exit button (with confirmation dialog - warns about losing progress)
* Question display area:
  * Question text (scrollable)
  * Question image (zoomable, pinch-to-zoom)
  * Answer options (A, B, C, D) - Radio buttons
* Action buttons:
  * "Mark Answer" button (saves answer and moves to next)
  * "Skip" button (marks as skipped)
* **No solution reveal during session:**
  * Solutions, correct answers, and explanations are hidden
  * Minimal UI focused on question-solving
  * Exam-like environment
* Navigation:
  * Previous button (disabled on first question)
  * Next button
  * Swipe gestures:
    * Swipe left: Next question
    * Swipe right: Previous question
* Progress indicator (linear progress bar)
* **Timer features:**
  * Elapsed time display (MM:SS format)
  * Optional time per question indicator
  * Warning when time is running low (if time limit set)

**Features:**
* **No solutions during session:** Maintains exam-like environment
* **Minimal, exam-like UI:** Focus on speed and recall
* **Timer enabled:** Shows elapsed time (mandatory display)
* **Auto-save progress:** Save answers and navigation state
* **Answer submission:** Quick mark and move to next question
* **Solutions shown after completion:** Detailed review in summary screen

**User Flow:**
1. User reads question
2. User selects answer option
3. User taps "Mark Answer" (answer saved, no solution shown)
4. User automatically moves to next question
5. Repeat until all questions completed
6. On completion, navigate to summary screen with detailed results

**Offline Support:**
* Cache session data
* Queue attempts for sync
* Timer continues offline

---

#### 5.4.3 Practice Session Summary Screen

**Purpose:** Display session results, statistics, and detailed question review

**UI Components:**
* Success/Completion animation
* **Summary statistics (common for both modes):**
  * Total questions
  * Correct answers
  * Incorrect answers
  * Skipped questions
  * Accuracy percentage
  * Time taken (for Revision Mode)
* Mistake category breakdown (pie chart)
* **Detailed question review section:**
  * Expandable list of all questions with:
    * Question text/image
    * Student's selected answer (highlighted)
    * Correct answer (highlighted in green)
    * Solution explanation (expandable)
    * Solution file/image viewer (if available)
    * Question result badge:
      * "Correct" (green)
      * "Incorrect" (red)
      * "Skipped" (yellow)
    * Attempt count (total attempts for this question so far)
    * Chapter name and subject badge
    * Mistake category (if applicable)
* **Mode-specific features:**
  * **Practice Mode:** Review section shows all questions with solutions (already seen during session)
  * **Revision Mode:** Review section is the first time solutions are shown - detailed breakdown with:
    * Side-by-side comparison of student answer vs correct answer
    * Full solution explanation
    * Learning points suggestions
* Weak questions list:
  * Questions with incorrect answers
  * Chapter name
  * Mistake category
  * "Retry" button for each
* Action buttons:
  * "Retry Incorrect Questions" (starts new session with only incorrect questions)
  * "Add to Revision" (marks weak questions for future revision)
  * "View Analytics"
  * "Back to Home"
* Export/share options (optional):
  * Share session summary
  * Export as PDF

**Features:**
* **Comprehensive review:** All questions with full details
* **Performance insights:** Accuracy trends, weak areas
* **Actionable feedback:** Direct actions to improve
* **Attempt tracking:** Shows how many times each question was attempted
* **Revision Mode emphasis:** First-time solution reveal after exam-like session

**User Flow:**
1. Session completion triggers summary screen
2. User views overall statistics
3. User reviews detailed question breakdown
4. User identifies weak areas
5. User takes action (retry, add to revision, view analytics)
6. User navigates back to home or starts new session



---

### 5.5 Analytics Screen

**Purpose:** View performance statistics and insights

**UI Components:**
* Overview cards:
  * Total errors logged
  * Average accuracy
  * Total practice sessions
* Subject-wise performance:
  * Pie chart
  * List with accuracy percentages
* Mistake category distribution:
  * Bar chart
* Weak chapters list:
  * Chapter name
  * Subject badge
  * Error count
  * Accuracy percentage
* Accuracy trend (line chart) - Last 7 days / 30 days
* Pull-to-refresh


---

### 5.6 Profile Screen

**Purpose:** Manage user profile and settings

**UI Components:**
* Profile header:
  * User name
  * Mobile number
  * Email (if provided)
* Profile information:
  * NEET attempt year
  * Preferred subjects
  * Edit button
* Statistics section:
  * Total errors logged
  * Total practice sessions
  * Average accuracy
* Settings section:
  * Notification preferences
  * Dark mode toggle
  * Language selection
  * About
  * Privacy policy
  * Terms of service
  * Logout button


---

## 6. Navigation Structure

### 6.1 Bottom Navigation Bar

**Tabs (5):**
1. **Home** - Dashboard and quick actions
2. **Error Log** - List of error logs
3. **Practice** - Start practice session
4. **Analytics** - Performance statistics
5. **Profile** - User profile and settings

**Features:**
* Bottom navigation bar with 5 tabs
* Tab switching with state management
* Screen navigation based on selected tab
* Persistent navigation state

### 6.2 Navigation Routes

**Route Structure:**
```plain
/ (Main Navigation)
  /home
  /error-logs
    /error-logs/:id (Detail)
    /error-logs/create (Create)
    /error-logs/:id/edit (Edit)
  /practice
    /practice/setup (Setup)
    /practice/session/:id (Session)
    /practice/session/:id/summary (Summary)
  /analytics
  /profile
    /profile/edit (Edit Profile)
/auth
  /auth/login
  /auth/register
  /auth/forgot-password
```

---

## 7. Offline Support & Sync

### 7.1 Offline Capabilities

**Features:**
* View cached error logs
* View cached practice sessions
* Create error logs offline (saved as drafts)
* Practice sessions offline (attempts queued)
* View analytics from cached data
* Local database (Hive/SQLite) for:
  * Error logs
  * Practice sessions
  * User profile
  * Analytics cache
* Sync service running in background

### 7.2 Sync Strategy

**Sync Triggers:**
* App launch
* Pull-to-refresh
* Network connectivity restored
* Background sync (every 15 minutes when app is open)

**Sync Process:**
1. Check network connectivity
2. Upload pending drafts (error logs)
3. Upload queued attempts
4. Download latest data from server
5. Merge with local data (conflict resolution)
6. Update UI

**Conflict Resolution:**
* Server timestamp wins for updates
* Local drafts are uploaded as new entries
* Last-write-wins for simple fields

---

## 8. Push Notifications (Future Development)

**Note:** Push notifications functionality is planned for future development phases.

**Planned Features:**
* Daily revision reminders
* Weak topic alerts
* Session completion reminders
* Firebase Cloud Messaging (FCM) integration
* Local notifications support

---

## 9. Camera & Image Features

### 9.1 Image Capture

**Features:**
* Camera capture with flash toggle
* Gallery selection
* Image cropping (auto + manual)
* Image enhancement:
  * Auto-brightness adjustment
  * Contrast enhancement
  * Rotation
* Image compression (before upload)

### 9.2 Image Display

**Features:**
* Cached network images
* Zoom and pan (pinch-to-zoom)
* Full-screen image viewer
* Loading placeholders
* Error handling (broken image icon)

---

## 10. Voice-to-Text Feature

**Features:**
* Voice input button in text fields
* Real-time transcription
* Language support (English, Hindi)
* Punctuation auto-insertion
* Error handling (permissions, network)
* Speech-to-text service initialization
* Real-time voice recognition
* Start/stop listening controls
* Multi-language support (English, Hindi)
* Permission handling for microphone access
* Error handling for unavailable services

**Usage:**
* Mistake description field
* Solution explanation field
* Notes in practice session

---

## 11. Dark Mode Support

### 11.1 Theme Configuration

**Light Theme:**
* Primary color: Blue (#2196F3)
* Background: White
* Text: Dark gray

**Dark Theme:**
* Primary color: Light blue (#64B5F6)
* Background: Dark gray (#121212)
* Text: Light gray

**Features:**
* Theme provider using Riverpod
* System theme detection
* Manual toggle in settings
* Persist user preference

---

## 12. Performance Optimization

### 12.1 Image Optimization

* Image compression before upload
* Lazy loading for image lists
* Thumbnail generation for list views
* Cached network images

### 12.2 List Optimization

* Efficient list rendering for large datasets
* Pagination for error logs
* Virtual scrolling
* Item recycling

### 12.3 Network Optimization

* Request caching
* Batch API calls where possible
* Retry mechanism with exponential backoff
* Request cancellation on screen dispose

---

## 13. Error Handling & User Feedback

### 13.1 Error Types

**Network Errors:**
* No internet connection
* Timeout errors
* Server errors (500, 503)

**Validation Errors:**
* Invalid input
* Missing required fields

**Authentication Errors:**
* Token expired
* Unauthorized access

### 13.2 User Feedback

**Loading States:**
* Shimmer loading for lists
* Circular progress for actions
* Skeleton screens

**Error Messages:**
* Toast messages for quick feedback
* Snackbars for actionable errors
* Error dialogs for critical errors

**Success Feedback:**
* Success animations
* Toast messages
* Haptic feedback (vibration)

---

## 14. Testing Requirements

### 14.1 Unit Testing

* Data models
* Repository logic
* Use cases
* Utility functions

### 14.2 Widget Testing

* UI components
* Screen navigation
* Form validation

### 14.3 Integration Testing

* API integration
* Offline sync
* Authentication flow

### 14.4 E2E Testing

* Complete user journeys
* Error logging flow
* Practice session flow

---

## 15. App Store Requirements

### 15.1 Android (Google Play)

* App icon (512x512)
* Feature graphic (1024x500)
* Screenshots (phone and tablet)
* Privacy policy URL
* App description
* Target SDK: 33+
* Minimum SDK: 23

### 15.2 iOS (App Store)

* App icon (1024x1024)
* Screenshots (all required sizes)
* Privacy policy URL
* App description
* Minimum iOS version: 12.0

---

## 16. Security Considerations

### 16.1 Data Security

* Secure storage for tokens (flutter_secure_storage)
* Encrypted local database
* Certificate pinning for API calls
* No sensitive data in logs

### 16.2 Authentication Security

* Token refresh mechanism
* Automatic logout on token expiry
* Biometric authentication (optional, future)

---

## 17. Analytics & Monitoring (Future Development)

**Note:** Analytics and monitoring functionality is planned for future development phases.

**Planned Features:**
* User analytics (screen views, feature usage)
* Error tracking and crash reporting
* Performance monitoring
* Integration with analytics services (Firebase Analytics, Sentry)

---

## 18. Future Enhancements

### 18.1 Planned Features

* Biometric authentication
* Widget support (home screen widgets)
* Apple Watch / Wear OS support
* AR question visualization
* Social sharing of achievements

### 18.2 Performance Improvements

* Offline-first architecture
* Advanced caching strategies
* Background sync optimization

---

## 19. Backend Technology Note

### 19.1 Backend Database Layer

**Prisma ORM:**
* The backend uses Prisma ORM for database access
* Type-safe database queries and migrations
* Automatic schema management
* Optimized query performance
* The mobile app communicates with REST APIs, which internally use Prisma for database operations

**Note:** Prisma is a backend-only technology. The mobile app interacts with the backend through REST APIs and does not directly use Prisma.

---

## 20. Appendix

### 20.1 API Base URLs

* **Development:** `http://localhost:8000/`

* **Production:** `https://api.errornotebook.com/`

### 20.2 App Versioning

* Version format: `MAJOR.MINOR.PATCH` (e.g., 1.0.0)
* Build number: Incremental for each release

### 20.3 Release Checklist

- [ ] All tests passing
- [ ] API integration verified
- [ ] Offline functionality tested
- [ ] App store assets prepared
- [ ] Privacy policy updated
- [ ] Release notes prepared

---

**Document End**

