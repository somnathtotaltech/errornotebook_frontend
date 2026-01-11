# REST API User Guide

**Error Notebook Backend API**  
Version: 1.0  
Last Updated: 2024

---

## Table of Contents

1. [Introduction](#introduction)
2. [Authentication](#authentication)
3. [API Endpoints](#api-endpoints)
   - [Authentication APIs](#authentication-apis)
   - [User Profile APIs](#user-profile-apis)
   - [Error Log Management APIs](#error-log-management-apis)
   - [Practice Session APIs](#practice-session-apis)
   - [Question Paper APIs](#question-paper-apis)
   - [Analytics APIs](#analytics-apis)
   - [File Upload APIs](#file-upload-apis)
   - [Admin APIs](#admin-apis)
4. [Error Handling](#error-handling)
5. [Best Practices](#best-practices)
6. [Code Examples](#code-examples)

---

## Introduction

### Base URLs

- **Development**: `http://localhost:8000/api/v1`
- **Production**: `https://api.errornotebook.com/api/v1`

### Static File Serving

Uploaded files are served via static endpoints:
- **Question Images**: `/api/v1/files/questions/<filename>`
- **Solution Files**: `/api/v1/files/solutions/<filename>`
- **Question Papers**: `/api/v1/files/papers/<filename>`
- **Analytics Reports**: `/api/v1/files/reports/<filename>`

These URLs are returned in API responses and can be accessed directly without authentication (files are public).

### API Versioning

All endpoints are prefixed with `/api/v1`. Future versions will use `/api/v2`, etc.

### Response Format

All API responses follow a standard format:

**Success Response:**
```json
{
  "success": true,
  "message": "Optional success message",
  "data": {
    // Response data
  }
}
```

**Error Response:**
```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Human-readable error message",
    "details": [
      // Optional additional error details (array for validation errors)
      { "field": "username", "message": "Username must be 3-50 characters" }
    ]
  }
}
```

**Note:** For validation errors, `details` is an array of field-specific error objects. For other errors, `details` may be omitted or contain additional context.

### HTTP Status Codes

| Code | Meaning |
|------|---------|
| 200 | Success |
| 201 | Created |
| 400 | Bad Request (validation error) |
| 401 | Unauthorized (authentication required) |
| 403 | Forbidden (insufficient permissions) |
| 404 | Not Found |
| 409 | Conflict (duplicate entry) |
| 413 | Payload Too Large (file size exceeded) |
| 415 | Unsupported Media Type (invalid file type) |
| 500 | Internal Server Error |

---

## Authentication

### JWT Token Flow

1. **Register or Login** to receive access token and refresh token
2. **Include token** in Authorization header for protected endpoints
3. **Refresh token** when access token expires
4. **Logout** to invalidate tokens

### Token Structure

- **Access Token**: Expires in 1 hour (configurable)
- **Refresh Token**: Expires in 7 days
- **Format**: `Bearer <token>`

### Authentication Header

Include the access token in the Authorization header:

```plain
Authorization: Bearer <your_access_token>
```

### Example Authentication Flow

```bash
# 1. Register or Login
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "johndoe",
    "password": "SecurePassword123!"
  }'

# Response includes token and refreshToken
# {
#   "success": true,
#   "data": {
#     "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
#     "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
#     "expiresIn": 3600
#   }
# }

# 2. Use token for authenticated requests
curl -X GET http://localhost:8000/api/v1/users/profile \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."

# 3. Refresh token when it expires
curl -X POST http://localhost:8000/api/v1/auth/refresh-token \
  -H "Content-Type: application/json" \
  -d '{
    "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
  }'
```

---

## API Endpoints

### Authentication APIs

#### Register User

**Endpoint:** `POST /api/v1/auth/register`

**Description:** Create a new user account and receive authentication tokens.

**Request:**
```json
{
  "username": "johndoe",
  "password": "SecurePassword123!",
  "name": "John Doe",
  "email": "john@example.com",
  "mobileNumber": "+919876543210",
  "neetAttemptYear": 2025,
  "preferredSubjects": ["BIOLOGY", "PHYSICS", "CHEMISTRY"]
}
```

**Response (201):**
```json
{
  "success": true,
  "message": "Registration successful",
  "data": {
    "user": {
      "id": "uuid",
      "username": "johndoe",
      "name": "John Doe",
      "email": "john@example.com",
      "mobileNumber": "+919876543210",
      "neetAttemptYear": 2025,
      "role": "STUDENT"
    },
    "token": "jwt_access_token",
    "refreshToken": "jwt_refresh_token",
    "expiresIn": 3600
  }
}
```

**Validation Rules:**
- `username`: 3-50 characters, unique
- `password`: Minimum 8 characters
- `name`: 1-100 characters, required
- `email`: Valid email format, optional, unique if provided
- `mobileNumber`: Valid mobile format, optional
- `neetAttemptYear`: Integer 2020-2030, optional

#### Login

**Endpoint:** `POST /api/v1/auth/login`

**Description:** Authenticate user and receive tokens.

**Request:**
```json
{
  "username": "johndoe",
  "password": "SecurePassword123!"
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "user": {
      "id": "uuid",
      "username": "johndoe",
      "name": "John Doe",
      "email": "john@example.com",
      "role": "STUDENT"
    },
    "token": "jwt_access_token",
    "refreshToken": "jwt_refresh_token",
    "expiresIn": 3600
  }
}
```

#### Check Username Availability

**Endpoint:** `GET /api/v1/auth/check-username?username=johndoe`

**Description:** Check if username is available for registration.

**Response (200):**
```json
{
  "success": true,
  "data": {
    "available": true
  }
}
```

#### Forgot Password

**Endpoint:** `POST /api/v1/auth/forgot-password`

**Description:** Request password reset link via email.

**Request:**
```json
{
  "username": "johndoe"
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Password reset link sent to registered email"
}
```

**Note:** 
- Always returns success message regardless of whether user exists (security best practice)
- If user exists and has email, password reset token is generated and email is sent
- Rate limiting applies to prevent abuse

#### Reset Password

**Endpoint:** `POST /api/v1/auth/reset-password`

**Description:** Reset password using token from email.

**Request:**
```json
{
  "token": "reset_token_from_email",
  "newPassword": "NewSecurePassword123!"
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Password reset successful"
}
```

#### Refresh Token

**Endpoint:** `POST /api/v1/auth/refresh-token`

**Description:** Get new access token using refresh token.

**Request:**
```json
{
  "refreshToken": "jwt_refresh_token"
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "token": "new_jwt_access_token",
    "expiresIn": 3600
  }
}
```

#### Logout

**Endpoint:** `POST /api/v1/auth/logout`

**Description:** Invalidate current access token.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "message": "Logged out successfully"
}
```

---

### User Profile APIs

#### Get User Profile

**Endpoint:** `GET /api/v1/users/profile`

**Description:** Get authenticated user's profile with statistics.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "username": "johndoe",
    "name": "John Doe",
    "email": "john@example.com",
    "mobileNumber": "+919876543210",
    "neetAttemptYear": 2025,
    "preferredSubjects": ["BIOLOGY", "PHYSICS", "CHEMISTRY"],
    "role": "STUDENT",
    "createdAt": "2024-01-01T00:00:00Z",
    "statistics": {
      "totalErrorsLogged": 150,
      "totalPracticeSessions": 45,
      "averageAccuracy": 72.5
    }
  }
}
```

#### Update User Profile

**Endpoint:** `PUT /api/v1/users/profile`

**Description:** Update authenticated user's profile (partial updates supported).

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "name": "John Doe Updated",
  "email": "newemail@example.com",
  "neetAttemptYear": 2026,
  "preferredSubjects": ["BIOLOGY", "CHEMISTRY"]
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Profile updated successfully",
  "data": {
    "id": "uuid",
    "username": "johndoe",
    "name": "John Doe Updated",
    "email": "newemail@example.com",
    "mobileNumber": "+919876543210",
    "neetAttemptYear": 2026,
    "preferredSubjects": ["BIOLOGY", "CHEMISTRY"],
    "role": "STUDENT",
    "updatedAt": "2024-01-15T10:30:00Z"
  }
}
```

---

### Error Log Management APIs

#### Get Chapter Suggestions

**Endpoint:** `GET /api/v1/error-logs/chapters?subject=BIOLOGY&search=Plant&limit=10`

**Description:** Get chapter name suggestions for autocomplete.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**
- `subject`: BIOLOGY | PHYSICS | CHEMISTRY (optional)
- `search`: string (optional) - Partial match
- `limit`: integer (default: 20, max: 50)

**Response (200):**
```json
{
  "success": true,
  "data": {
    "chapters": [
      "Plant Physiology",
      "Plant Kingdom",
      "Plant Growth and Development"
    ]
  }
}
```

#### Create Error Log

**Endpoint:** `POST /api/v1/error-logs`

**Description:** Create a new error log entry.

**Headers:** 
- `Authorization: Bearer <token>`
- `Content-Type: multipart/form-data`

**Form Data:**
- `questionText`: string (max 5000 chars, optional)
- `questionImage`: file (optional) - Image file (JPG, PNG, WEBP, max 10MB)
- `questionImageUrl`: string (optional) - URL of pre-uploaded question image
- `subject`: BIOLOGY | PHYSICS | CHEMISTRY (required)
- `chapter`: string (min 1, max 200 chars, required)
- `mistakeCategory`: CONCEPTUAL_ERROR | SILLY_MISTAKE | TIME_MANAGEMENT_ISSUE | KNOWLEDGE_GAP (required)
- `correctOption`: string (required, non-empty)
- `mistakeDescription`: string (min 1, max 2000 chars, required)
- `solutionExplanation`: string (max 10000 chars, optional)
- `solutionFile`: file (optional) - PDF or image (max 10MB)
- `solutionFileUrl`: string (optional) - URL of pre-uploaded solution file

**Note:** At least one of `questionText`, `questionImage`, or `questionImageUrl` must be provided. You can use pre-uploaded file URLs from the file upload endpoints instead of uploading files directly.

**Response (201):**
```json
{
  "success": true,
  "message": "Error log created successfully",
  "data": {
    "id": "uuid",
    "questionText": "What is the formula for photosynthesis?",
    "questionImageUrl": "https://storage.example.com/questions/uuid.jpg",
    "subject": "BIOLOGY",
    "chapter": "Plant Physiology",
    "mistakeCategory": "CONCEPTUAL_ERROR",
    "correctOption": "A",
    "mistakeDescription": "Forgot the role of chlorophyll",
    "solutionExplanation": "Photosynthesis requires chlorophyll...",
    "solutionFileUrl": "https://storage.example.com/solutions/uuid.pdf",
    "attemptCount": 0,
    "createdAt": "2024-01-15T10:30:00Z"
  }
}
```

#### Get Error Logs (List)

**Endpoint:** `GET /api/v1/error-logs`

**Description:** Get paginated list of error logs with filtering.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**
- `subject`: BIOLOGY | PHYSICS | CHEMISTRY (optional)
- `chapter`: string (optional) - Partial match
- `mistakeCategory`: CONCEPTUAL_ERROR | SILLY_MISTAKE | TIME_MANAGEMENT_ISSUE | KNOWLEDGE_GAP (optional)
- `attemptCount`: integer (optional) - Exact match
- `attemptCountFilter`: NEVER_ATTEMPTED | ATTEMPTED_ONCE | ATTEMPTED_MULTIPLE (optional)
- `startDate`: ISO 8601 datetime string (optional) - Filter by creation date (start)
- `endDate`: ISO 8601 datetime string (optional) - Filter by creation date (end)
- `search`: string (optional) - Full-text search
- `page`: integer (default: 1)
- `limit`: integer (default: 20, max: 100)
- `sortBy`: createdAt | updatedAt | attemptCount (default: createdAt)
- `sortOrder`: ASC | DESC (default: DESC)

**Response (200):**
```json
{
  "success": true,
  "data": {
    "errorLogs": [
      {
        "id": "uuid",
        "questionText": "What is the formula for photosynthesis?",
        "questionImageUrl": "https://storage.example.com/questions/uuid.jpg",
        "subject": "BIOLOGY",
        "chapter": "Plant Physiology",
        "mistakeCategory": "CONCEPTUAL_ERROR",
        "correctOption": "A",
        "mistakeDescription": "Forgot the role of chlorophyll",
        "solutionExplanation": "Photosynthesis requires chlorophyll...",
        "solutionFileUrl": "https://storage.example.com/solutions/uuid.pdf",
        "attemptCount": 2,
        "isMarkedForRevision": true,
        "createdAt": "2024-01-15T10:30:00Z",
        "updatedAt": "2024-01-20T14:20:00Z"
      }
    ],
    "pagination": {
      "currentPage": 1,
      "totalPages": 5,
      "totalItems": 95,
      "itemsPerPage": 20,
      "hasNextPage": true,
      "hasPreviousPage": false
    }
  }
}
```

#### Get Single Error Log

**Endpoint:** `GET /api/v1/error-logs/:id`

**Description:** Get detailed error log with attempt history.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "questionText": "What is the formula for photosynthesis?",
    "questionImageUrl": "https://storage.example.com/questions/uuid.jpg",
    "subject": "BIOLOGY",
    "chapter": "Plant Physiology",
    "mistakeCategory": "CONCEPTUAL_ERROR",
    "correctOption": "A",
    "mistakeDescription": "Forgot the role of chlorophyll",
    "solutionExplanation": "Photosynthesis requires chlorophyll...",
    "solutionFileUrl": "https://storage.example.com/solutions/uuid.pdf",
    "attemptCount": 2,
    "isMarkedForRevision": true,
    "attemptHistory": [
      {
        "id": "attempt_uuid",
        "status": "SOLVED_CORRECTLY",
        "selectedAnswer": "A",
        "isCorrect": true,
        "attemptedAt": "2024-01-20T14:20:00Z"
      }
    ],
    "createdAt": "2024-01-15T10:30:00Z",
    "updatedAt": "2024-01-20T14:20:00Z"
  }
}
```

#### Update Error Log

**Endpoint:** `PUT /api/v1/error-logs/:id`

**Description:** Update error log (supports partial updates).

**Headers:** 
- `Authorization: Bearer <token>`
- `Content-Type: multipart/form-data` (if files) or `application/json`

**Request (JSON):**
```json
{
  "chapter": "Updated Chapter Name",
  "mistakeCategory": "SILLY_MISTAKE",
  "isMarkedForRevision": true
}
```

**Request (Multipart - with file):**
```plain
Content-Type: multipart/form-data

questionImage: <binary file>
questionImageUrl: "https://storage.example.com/questions/uuid.jpg" (optional, if using pre-uploaded file)
mistakeDescription: "Updated mistake description"
solutionFileUrl: "https://storage.example.com/solutions/uuid.pdf" (optional, if using pre-uploaded file)
```

**Note:** All fields are optional (partial updates supported). You can provide either file uploads or pre-uploaded file URLs. Use multipart/form-data when updating files, or application/json for text-only updates.

**Response (200):**
```json
{
  "success": true,
  "message": "Error log updated successfully",
  "data": {
    "id": "uuid",
    "questionText": "Updated question text",
    "subject": "BIOLOGY",
    "chapter": "Updated Chapter Name",
    "mistakeCategory": "SILLY_MISTAKE",
    "correctOption": "B",
    "mistakeDescription": "Updated mistake description",
    "solutionExplanation": "Updated solution",
    "updatedAt": "2024-01-20T15:00:00Z"
  }
}
```

**Note:** 
- Supports both JSON and multipart/form-data
- Use multipart/form-data when updating files
- Use application/json for text-only updates
- All fields are optional (partial updates supported)
- `isMarkedForRevision` can be updated via this endpoint

#### Delete Error Log

**Endpoint:** `DELETE /api/v1/error-logs/:id`

**Description:** Soft delete an error log.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "message": "Error log deleted successfully"
}
```

#### Bulk Delete Error Logs

**Endpoint:** `DELETE /api/v1/error-logs/bulk`

**Description:** Soft delete multiple error logs.

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "errorLogIds": ["uuid1", "uuid2", "uuid3"]
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "3 error logs deleted successfully",
  "data": {
    "deletedCount": 3
  }
}
```

#### Bulk Update Mistake Category

**Endpoint:** `PUT /api/v1/error-logs/bulk-update-category`

**Description:** Update mistake category for multiple error logs.

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "errorLogIds": ["uuid1", "uuid2"],
  "mistakeCategory": "CONCEPTUAL_ERROR"
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Mistake category updated for 2 error logs",
  "data": {
    "updatedCount": 2
  }
}
```

---

### Practice Session APIs

#### Create Practice Session

**Endpoint:** `POST /api/v1/practice-sessions`

**Description:** Create a new practice or revision session.

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "sessionType": "PRACTICE",
  "filters": {
    "numberOfQuestions": 20,
    "subjects": ["BIOLOGY", "PHYSICS"],
    "chapters": ["Plant Physiology", "Mechanics"],
    "mistakeCategories": ["CONCEPTUAL_ERROR", "KNOWLEDGE_GAP"],
    "attemptCountFilter": "NEVER_ATTEMPTED"
  }
}
```

**Response (201):**
```json
{
  "success": true,
  "message": "Practice session created successfully",
  "data": {
    "id": "session_uuid",
    "sessionType": "PRACTICE",
    "status": "IN_PROGRESS",
    "filters": {
      "numberOfQuestions": 20,
      "subjects": ["BIOLOGY", "PHYSICS"],
      "chapters": ["Plant Physiology", "Mechanics"]
    },
    "totalQuestions": 20,
    "currentQuestionIndex": 0,
    "questions": [
      {
        "questionId": "uuid1",
        "questionText": "Question 1 text",
        "questionImageUrl": "https://storage.example.com/questions/uuid1.jpg",
        "subject": "BIOLOGY",
        "chapter": "Plant Physiology",
        "correctOption": "A",
        "solutionExplanation": "Solution explanation..."
      }
    ],
    "startedAt": "2024-01-20T16:00:00Z"
  }
}
```

#### Get Practice Session

**Endpoint:** `GET /api/v1/practice-sessions/:id`

**Description:** Get practice session details with progress.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "session_uuid",
    "sessionType": "PRACTICE",
    "status": "IN_PROGRESS",
    "filters": {
      "subjects": ["BIOLOGY"],
      "numberOfQuestions": 20
    },
    "totalQuestions": 20,
    "currentQuestionIndex": 5,
    "questions": [
      {
        "questionId": "uuid1",
        "questionText": "Question text",
        "questionImageUrl": "https://storage.example.com/questions/uuid1.jpg",
        "subject": "BIOLOGY",
        "chapter": "Plant Physiology",
        "correctOption": "A",
        "solutionExplanation": "Solution..."
      }
    ],
    "attempts": [
      {
        "questionId": "uuid1",
        "status": "SOLVED_CORRECTLY",
        "attemptedAt": "2024-01-20T16:05:00Z"
      }
    ],
    "startedAt": "2024-01-20T16:00:00Z"
  }
}
```

#### Submit Question Attempt

**Endpoint:** `POST /api/v1/practice-sessions/:sessionId/attempts`

**Description:** Submit answer for a question in practice session.

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "questionId": "uuid",
  "selectedAnswer": "A",
  "status": "SOLVED_CORRECTLY",
  "notes": "Understood the concept now",
  "timeSpent": 120
}
```

**Note:** 
- `selectedAnswer` is optional (string, e.g., "A", "B", "C", "D")
- `status` is required and can be:
  - `SOLVED_CORRECTLY`: User solved correctly
  - `UNABLE_TO_SOLVE`: User couldn't solve
  - `INCORRECT`: User attempted but got wrong answer
- `notes` is optional (max 1000 characters)
- `timeSpent` is optional (integer, seconds)

**Response (201):**
```json
{
  "success": true,
  "message": "Attempt recorded successfully",
  "data": {
    "attemptId": "attempt_uuid",
    "questionId": "uuid",
    "selectedAnswer": "A",
    "status": "SOLVED_CORRECTLY",
    "isCorrect": true,
    "correctOption": "A",
    "solutionExplanation": "Solution explanation...",
    "attemptedAt": "2024-01-20T16:10:00Z",
    "questionAttemptCount": 3
  }
}
```

#### Update Session Progress

**Endpoint:** `PUT /api/v1/practice-sessions/:id/progress`

**Description:** Update current question index (for navigation).

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "currentQuestionIndex": 5
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Session progress updated",
  "data": {
    "currentQuestionIndex": 5,
    "totalQuestions": 20
  }
}
```

#### Complete Practice Session

**Endpoint:** `POST /api/v1/practice-sessions/:id/complete`

**Description:** Mark session as completed and generate summary.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "message": "Session completed successfully",
  "data": {
    "sessionId": "session_uuid",
    "status": "COMPLETED",
    "summary": {
      "totalQuestions": 20,
      "attemptedQuestions": 18,
      "correctAnswers": 12,
      "incorrectAnswers": 4,
      "unableToSolve": 2,
      "accuracy": 66.67,
      "mistakeCategoryBreakdown": {
        "CONCEPTUAL_ERROR": 8,
        "SILLY_MISTAKE": 3,
        "KNOWLEDGE_GAP": 5,
        "TIME_MANAGEMENT_ISSUE": 2
      },
      "weakQuestions": [
        {
          "questionId": "uuid1",
          "chapter": "Plant Physiology",
          "mistakeCategory": "CONCEPTUAL_ERROR"
        }
      ]
    },
    "completedAt": "2024-01-20T17:00:00Z"
  }
}
```

#### Get User's Practice Sessions

**Endpoint:** `GET /api/v1/practice-sessions`

**Description:** List all practice sessions with optional filtering.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**
- `status`: IN_PROGRESS | COMPLETED | ABANDONED (optional) - Filter by session status
- `sessionType`: PRACTICE | REVISION (optional) - Filter by session type
- `page`: integer (default: 1) - Page number for pagination
- `limit`: integer (default: 20) - Items per page

**Response (200):**
```json
{
  "success": true,
  "data": {
    "sessions": [
      {
        "id": "session_uuid",
        "sessionType": "PRACTICE",
        "status": "COMPLETED",
        "totalQuestions": 20,
        "startedAt": "2024-01-20T16:00:00Z",
        "completedAt": "2024-01-20T17:00:00Z"
      }
    ],
    "pagination": {
      "currentPage": 1,
      "totalPages": 3,
      "totalItems": 45,
      "itemsPerPage": 20,
      "hasNextPage": true,
      "hasPreviousPage": false
    }
  }
}
```

---

### Question Paper APIs

#### Generate Question Paper PDF

**Endpoint:** `POST /api/v1/question-papers/generate`

**Description:** Generate PDF question paper from filtered error logs.

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "filters": {
    "numberOfQuestions": 25,
    "subjects": ["BIOLOGY", "PHYSICS"],
    "chapters": ["Plant Physiology"],
    "mistakeCategories": ["CONCEPTUAL_ERROR"],
    "attemptCountFilter": "NEVER_ATTEMPTED"
  },
  "includeAnswerSpace": true,
  "randomizeOrder": true
}
```

**Response (201):**
```json
{
  "success": true,
  "message": "Question paper generated successfully",
  "data": {
    "id": "paper_uuid",
    "pdfUrl": "https://storage.example.com/papers/uuid.pdf",
    "filters": {
      "numberOfQuestions": 25,
      "subjects": ["BIOLOGY", "PHYSICS"]
    },
    "questionCount": 25,
    "generatedAt": "2024-01-20T18:00:00Z",
    "expiresAt": "2024-01-27T18:00:00Z"
  }
}
```

#### Get Question Paper

**Endpoint:** `GET /api/v1/question-papers/:id`

**Description:** Get question paper details and PDF URL.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "paper_uuid",
    "pdfUrl": "https://storage.example.com/papers/uuid.pdf",
    "filters": {
      "subjects": ["BIOLOGY"],
      "numberOfQuestions": 25
    },
    "questionCount": 25,
    "generatedAt": "2024-01-20T18:00:00Z",
    "expiresAt": "2024-01-27T18:00:00Z"
  }
}
```

#### List Question Papers

**Endpoint:** `GET /api/v1/question-papers`

**Description:** List all generated question papers.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**
- `page`: integer (default: 1)
- `limit`: integer (default: 20)

**Response (200):**
```json
{
  "success": true,
  "data": {
    "questionPapers": [
      {
        "id": "paper_uuid",
        "pdfUrl": "https://storage.example.com/papers/uuid.pdf",
        "questionCount": 25,
        "generatedAt": "2024-01-20T18:00:00Z"
      }
    ],
    "pagination": {
      "currentPage": 1,
      "totalPages": 2,
      "totalItems": 30
    }
  }
}
```

---

### Analytics APIs

#### Get Dashboard Statistics

**Endpoint:** `GET /api/v1/analytics/dashboard`

**Description:** Get comprehensive dashboard statistics.

**Headers:** `Authorization: Bearer <token>`

**Response (200):**
```json
{
  "success": true,
  "data": {
    "overview": {
      "totalErrorsLogged": 150,
      "totalPracticeSessions": 45,
      "totalQuestionsAttempted": 320,
      "averageAccuracy": 72.5,
      "totalChapters": 25
    },
    "subjectWisePerformance": {
      "BIOLOGY": {
        "totalErrors": 60,
        "totalAttempts": 120,
        "correctAnswers": 85,
        "accuracy": 70.83
      },
      "PHYSICS": {
        "totalErrors": 50,
        "totalAttempts": 100,
        "correctAnswers": 75,
        "accuracy": 75.0
      },
      "CHEMISTRY": {
        "totalErrors": 40,
        "totalAttempts": 100,
        "correctAnswers": 72,
        "accuracy": 72.0
      }
    },
    "mistakeCategoryDistribution": {
      "CONCEPTUAL_ERROR": 65,
      "SILLY_MISTAKE": 35,
      "KNOWLEDGE_GAP": 30,
      "TIME_MANAGEMENT_ISSUE": 20
    },
    "weakChapters": [
      {
        "chapter": "Plant Physiology",
        "subject": "BIOLOGY",
        "errorCount": 15,
        "accuracy": 55.0
      }
    ],
    "recentActivity": {
      "lastErrorLogged": "2024-01-20T15:00:00Z",
      "lastPracticeSession": "2024-01-20T16:00:00Z",
      "lastQuestionPaperGenerated": "2024-01-19T10:00:00Z"
    }
  }
}
```

#### Get Performance Trends

**Endpoint:** `GET /api/v1/analytics/trends`

**Description:** Get performance trends over time.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**
- `startDate`: ISO 8601 date string (optional) - Start date for trend analysis
- `endDate`: ISO 8601 date string (optional) - End date for trend analysis
- `subject`: BIOLOGY | PHYSICS | CHEMISTRY (optional) - Filter by subject
- `groupBy`: DAY | WEEK | MONTH (default: WEEK) - Time grouping for trends

**Response (200):**
```json
{
  "success": true,
  "data": {
    "accuracyTrend": [
      {
        "period": "2024-01-01",
        "accuracy": 65.0,
        "attempts": 20
      }
    ],
    "errorLogTrend": [
      {
        "period": "2024-01-01",
        "errorsLogged": 10
      }
    ],
    "improvementRate": 1.54
  }
}
```

#### Get Chapter-Wise Performance

**Endpoint:** `GET /api/v1/analytics/chapters`

**Description:** Get detailed chapter-wise performance metrics.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**
- `subject`: BIOLOGY | PHYSICS | CHEMISTRY (optional) - Filter by subject
- `sortBy`: errorCount | accuracy (default: errorCount) - Sort field
- `sortOrder`: ASC | DESC (default: DESC) - Sort direction

**Response (200):**
```json
{
  "success": true,
  "data": {
    "chapters": [
      {
        "chapter": "Plant Physiology",
        "subject": "BIOLOGY",
        "totalErrors": 15,
        "totalAttempts": 30,
        "correctAnswers": 18,
        "accuracy": 60.0,
        "mistakeCategoryBreakdown": {
          "CONCEPTUAL_ERROR": 10,
          "KNOWLEDGE_GAP": 5
        }
      },
      {
        "chapter": "Cell Biology",
        "subject": "BIOLOGY",
        "totalErrors": 12,
        "totalAttempts": 25,
        "correctAnswers": 20,
        "accuracy": 80.0
      }
    ]
  }
}
```

#### Export Analytics Report

**Endpoint:** `POST /api/v1/analytics/export`

**Description:** Generate and export analytics report as PDF.

**Headers:** `Authorization: Bearer <token>`

**Request:**
```json
{
  "reportType": "COMPREHENSIVE",
  "includeCharts": true,
  "dateRange": {
    "startDate": "2024-01-01",
    "endDate": "2024-01-31"
  }
}
```

**Note:** 
- `reportType` is optional (default: "COMPREHENSIVE") and can be:
  - `COMPREHENSIVE`: Full analytics report
  - `SUBJECT_WISE`: Subject-wise breakdown
  - `CHAPTER_WISE`: Chapter-wise breakdown
- `includeCharts` is optional (default: false)
- `dateRange` is optional with `startDate` and `endDate` (ISO 8601 format)

**Response (201):**
```json
{
  "success": true,
  "message": "Analytics report generated successfully",
  "data": {
    "reportUrl": "https://storage.example.com/reports/uuid.pdf",
    "generatedAt": "2024-01-20T19:00:00Z"
  }
}
```

---

### File Upload APIs

#### Upload Question Image

**Endpoint:** `POST /api/v1/files/upload-question`

**Description:** Upload question image file (for pre-upload before form submission).

**Headers:** 
- `Authorization: Bearer <token>`
- `Content-Type: multipart/form-data`

**Form Data:**
- `file`: file (required) - Image file (JPG, JPEG, PNG, WEBP, max 10MB)

**Response (200):**
```json
{
  "success": true,
  "data": {
    "fileUrl": "https://storage.example.com/questions/temp_uuid.jpg",
    "fileId": "temp_uuid",
    "expiresAt": "2024-01-21T00:00:00Z"
  }
}
```

**File Constraints:**
- Allowed types: JPG, JPEG, PNG, WEBP
- Max size: 10MB
- Max dimensions: 4000x4000 pixels
- Expires after 24 hours if not used

**Use Case:**
- Pre-upload question images before creating error log
- Allows preview before form submission
- Use the returned `fileUrl` in the `questionImageUrl` field when creating error logs

#### Upload Solution File

**Endpoint:** `POST /api/v1/files/upload-solution`

**Description:** Upload solution file (image or PDF).

**Headers:** 
- `Authorization: Bearer <token>`
- `Content-Type: multipart/form-data`

**Form Data:**
- `file`: file (required) - PDF or image (JPG, JPEG, PNG, WEBP, max 10MB)

**Response (200):**
```json
{
  "success": true,
  "data": {
    "fileUrl": "https://storage.example.com/solutions/temp_uuid.pdf",
    "fileId": "temp_uuid",
    "expiresAt": "2024-01-21T00:00:00Z"
  }
}
```

**File Constraints:**
- Allowed types: PDF, JPG, JPEG, PNG, WEBP
- Max size: 10MB
- Images: Max 4000x4000 pixels
- Expires after 24 hours if not used

**Use Case:**
- Upload solution files for error logs
- Supports both PDF and image solutions
- Use the returned `fileUrl` in the `solutionFileUrl` field when creating/updating error logs

---

### Admin APIs

**Note:** All admin APIs require ADMIN role. Access is restricted to authenticated admin users only.

#### List All Users

**Endpoint:** `GET /api/v1/admin/users`

**Description:** Get paginated list of all users with filtering.

**Headers:** `Authorization: Bearer <admin_token>`

**Query Parameters:**
- `page`: integer (default: 1)
- `limit`: integer (default: 20, max: 100)
- `search`: string (optional) - Search in username, name, email
- `role`: STUDENT | ADMIN (optional)
- `isActive`: boolean (optional)
- `sortBy`: createdAt | username | name (default: createdAt)
- `sortOrder`: ASC | DESC (default: DESC)

**Response (200):**
```json
{
  "success": true,
  "data": {
    "users": [
      {
        "id": "uuid",
        "username": "johndoe",
        "name": "John Doe",
        "email": "john@example.com",
        "mobileNumber": "+919876543210",
        "role": "STUDENT",
        "neetAttemptYear": 2025,
        "preferredSubjects": ["Biology", "Physics"],
        "isActive": true,
        "createdAt": "2024-01-01T00:00:00Z",
        "lastLoginAt": "2024-01-15T10:30:00Z"
      }
    ],
    "pagination": {
      "currentPage": 1,
      "totalPages": 5,
      "totalItems": 95,
      "itemsPerPage": 20,
      "hasNextPage": true,
      "hasPreviousPage": false
    }
  }
}
```

#### Get User Details

**Endpoint:** `GET /api/v1/admin/users/:id`

**Description:** Get detailed user information with statistics.

**Headers:** `Authorization: Bearer <admin_token>`

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "username": "johndoe",
    "name": "John Doe",
    "email": "john@example.com",
    "mobileNumber": "+919876543210",
    "role": "STUDENT",
    "neetAttemptYear": 2025,
    "preferredSubjects": ["Biology", "Physics", "Chemistry"],
    "isActive": true,
    "createdAt": "2024-01-01T00:00:00Z",
    "lastLoginAt": "2024-01-15T10:30:00Z",
    "statistics": {
      "totalErrorsLogged": 150,
      "totalPracticeSessions": 45,
      "averageAccuracy": 72.5
    }
  }
}
```

#### Create User

**Endpoint:** `POST /api/v1/admin/users`

**Description:** Create a new user account (admin only).

**Headers:** `Authorization: Bearer <admin_token>`

**Request:**
```json
{
  "username": "newuser",
  "password": "SecurePassword123!",
  "name": "New User",
  "email": "newuser@example.com",
  "mobileNumber": "+919876543210",
  "role": "STUDENT",
  "neetAttemptYear": 2025,
  "preferredSubjects": ["Biology", "Physics", "Chemistry"]
}
```

**Note:** 
- `role` defaults to `STUDENT` if not provided
- All fields except `username`, `password`, and `name` are optional
- Empty strings for optional fields are normalized to `undefined`
- `preferredSubjects` should be an array of strings (e.g., ["BIOLOGY", "PHYSICS", "CHEMISTRY"])

**Response (201):**
```json
{
  "success": true,
  "message": "User created successfully",
  "data": {
    "id": "uuid",
    "username": "newuser",
    "name": "New User",
    "email": "newuser@example.com",
    "role": "STUDENT",
    "createdAt": "2024-01-20T10:00:00Z"
  }
}
```

#### Update User

**Endpoint:** `PUT /api/v1/admin/users/:id`

**Description:** Update user information (admin only).

**Headers:** `Authorization: Bearer <admin_token>`

**Request:**
```json
{
  "name": "Updated Name",
  "email": "updated@example.com",
  "mobileNumber": "+919876543210",
  "neetAttemptYear": 2026,
  "preferredSubjects": ["Biology", "Chemistry"],
  "isActive": true
}
```

**Note:** All fields are optional (partial updates supported). Username and role cannot be changed via this endpoint.

**Response (200):**
```json
{
  "success": true,
  "message": "User updated successfully",
  "data": {
    "id": "uuid",
    "username": "johndoe",
    "name": "Updated Name",
    "email": "updated@example.com",
    "updatedAt": "2024-01-20T11:00:00Z"
  }
}
```

#### Delete User

**Endpoint:** `DELETE /api/v1/admin/users/:id`

**Description:** Soft delete a user account (admin only).

**Headers:** `Authorization: Bearer <admin_token>`

**Response (200):**
```json
{
  "success": true,
  "message": "User deleted successfully"
}
```

#### Reset User Password

**Endpoint:** `POST /api/v1/admin/users/:id/reset-password`

**Description:** Reset any user's password (admin only).

**Headers:** `Authorization: Bearer <admin_token>`

**Request:**
```json
{
  "newPassword": "NewSecurePassword123!"
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Password reset successfully"
}
```

#### Activate/Deactivate User

**Endpoint:** `PUT /api/v1/admin/users/:id/status`

**Description:** Activate or deactivate user account (admin only).

**Headers:** `Authorization: Bearer <admin_token>`

**Request:**
```json
{
  "isActive": false
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "User status updated successfully",
  "data": {
    "id": "uuid",
    "username": "johndoe",
    "isActive": false
  }
}
```

---

## Error Handling

### Standard Error Response Format

All error responses follow this structure:

```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Human-readable error message",
    "details": {
      // Optional additional error details
    }
  }
}
```

### Common Error Codes

| HTTP Status | Error Code | Description |
|------------|-----------|-------------|
| 400 | VALIDATION_ERROR | Request validation failed |
| 400 | INSUFFICIENT_QUESTIONS | Not enough questions match criteria |
| 400 | INVALID_TOKEN | Invalid or expired token |
| 400 | REGISTRATION_ERROR | Registration failed |
| 400 | RESET_ERROR | Password reset failed |
| 400 | FILE_UPLOAD_ERROR | File upload failed (Multer error) |
| 400 | ERROR | Generic error (check message for details) |
| 401 | UNAUTHORIZED | Missing or invalid authentication token |
| 401 | INVALID_CREDENTIALS | Invalid username or password |
| 401 | INVALID_TOKEN | Invalid or expired refresh token |
| 403 | FORBIDDEN | User does not have permission |
| 404 | NOT_FOUND | Resource not found |
| 404 | ERROR_LOG_NOT_FOUND | Error log not found or access denied |
| 404 | USER_NOT_FOUND | User not found |
| 409 | DUPLICATE_ENTRY | Resource already exists |
| 409 | USERNAME_EXISTS | Username already exists |
| 413 | FILE_TOO_LARGE | Uploaded file exceeds size limit |
| 415 | UNSUPPORTED_MEDIA_TYPE | File type not supported |
| 500 | ERROR | Internal server error |
| 500 | INTERNAL_SERVER_ERROR | Internal server error |
| 500 | DATABASE_ERROR | Database operation failed |
| 500 | LOGIN_ERROR | Login failed |
| 500 | LOGOUT_ERROR | Logout failed |

### Error Handling Example

```javascript
try {
  const response = await fetch('/api/v1/error-logs', {
    headers: {
      'Authorization': `Bearer ${token}`
    }
  });
  
  const data = await response.json();
  
  if (!data.success) {
    // Handle error
    switch (data.error.code) {
      case 'VALIDATION_ERROR':
        console.error('Validation failed:', data.error.details);
        break;
      case 'UNAUTHORIZED':
        // Redirect to login
        window.location.href = '/login';
        break;
      default:
        console.error('Error:', data.error.message);
    }
  } else {
    // Handle success
    console.log('Data:', data.data);
  }
} catch (error) {
  console.error('Network error:', error);
}
```

---

## Best Practices

### Rate Limiting

- **API requests**: 5000 per user per hour
- **File uploads**: 1000 per user per hour
- **Authentication requests**: 20 per IP per hour

When rate limit is exceeded, you'll receive a 429 status code. Implement exponential backoff for retries.

### Pagination

Always use pagination for list endpoints:

```javascript
// Good: Use pagination
GET /api/v1/error-logs?page=1&limit=20

// Bad: Request all data at once
GET /api/v1/error-logs?limit=10000
```

### File Upload Best Practices

1. **Pre-upload files** before form submission for better UX
2. **Validate file size** on client side before upload
3. **Show upload progress** to users
4. **Handle expiration**: Files expire after 24 hours if not used

### Caching Recommendations

- Cache user profile data (5 minutes TTL)
- Cache dashboard statistics (10 minutes TTL)
- Don't cache authentication tokens
- Implement cache invalidation on updates

### Token Management

1. **Store tokens securely**: Use httpOnly cookies or secure storage
2. **Refresh before expiry**: Refresh token when 80% of expiry time has passed
3. **Handle token expiration**: Implement automatic token refresh
4. **Logout properly**: Call logout endpoint to invalidate tokens

### Error Handling

1. **Always check `success` field** in response
2. **Handle specific error codes** appropriately
3. **Show user-friendly messages** for validation errors
4. **Log errors** for debugging
5. **Implement retry logic** for network errors

---

## Code Examples

### JavaScript/TypeScript Example

```typescript
// API Client Class
class ErrorNotebookAPI {
  private baseURL = 'http://localhost:8000/api/v1';
  private token: string | null = null;

  setToken(token: string) {
    this.token = token;
  }

  private async request(endpoint: string, options: RequestInit = {}) {
    const headers: HeadersInit = {
      'Content-Type': 'application/json',
      ...options.headers,
    };

    if (this.token) {
      headers['Authorization'] = `Bearer ${this.token}`;
    }

    const response = await fetch(`${this.baseURL}${endpoint}`, {
      ...options,
      headers,
    });

    const data = await response.json();

    if (!data.success) {
      throw new Error(data.error.message);
    }

    return data.data;
  }

  // Authentication
  async login(username: string, password: string) {
    const data = await this.request('/auth/login', {
      method: 'POST',
      body: JSON.stringify({ username, password }),
    });
    this.setToken(data.token);
    return data;
  }

  // Error Logs
  async getErrorLogs(filters: any = {}) {
    const params = new URLSearchParams(filters);
    return this.request(`/error-logs?${params}`);
  }

  async createErrorLog(errorLogData: any) {
    const formData = new FormData();
    Object.keys(errorLogData).forEach(key => {
      if (errorLogData[key] !== undefined) {
        formData.append(key, errorLogData[key]);
      }
    });

    return this.request('/error-logs', {
      method: 'POST',
      headers: {}, // Let browser set Content-Type for FormData
      body: formData,
    });
  }
}

// Usage
const api = new ErrorNotebookAPI();
await api.login('johndoe', 'password123');
const errorLogs = await api.getErrorLogs({ page: 1, limit: 20 });
```

### cURL Examples

```bash
# Register
curl -X POST http://localhost:8000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "johndoe",
    "password": "SecurePassword123!",
    "name": "John Doe"
  }'

# Login
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "johndoe",
    "password": "SecurePassword123!"
  }'

# Get Profile
curl -X GET http://localhost:8000/api/v1/users/profile \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"

# Create Error Log
curl -X POST http://localhost:8000/api/v1/error-logs \
  -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  -F "subject=BIOLOGY" \
  -F "chapter=Plant Physiology" \
  -F "mistakeCategory=CONCEPTUAL_ERROR" \
  -F "correctOption=A" \
  -F "mistakeDescription=Forgot the role of chlorophyll" \
  -F "questionImage=@question.jpg"

# Get Error Logs
curl -X GET "http://localhost:8000/api/v1/error-logs?subject=BIOLOGY&page=1&limit=20" \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

### React Example

```typescript
import { useState, useEffect } from 'react';

function ErrorLogList() {
  const [errorLogs, setErrorLogs] = useState([]);
  const [loading, setLoading] = useState(true);
  const token = localStorage.getItem('token');

  useEffect(() => {
    async function fetchErrorLogs() {
      try {
        const response = await fetch('/api/v1/error-logs?page=1&limit=20', {
          headers: {
            'Authorization': `Bearer ${token}`
          }
        });
        
        const data = await response.json();
        
        if (data.success) {
          setErrorLogs(data.data.errorLogs);
        } else {
          console.error('Error:', data.error.message);
        }
      } catch (error) {
        console.error('Network error:', error);
      } finally {
        setLoading(false);
      }
    }

    fetchErrorLogs();
  }, [token]);

  if (loading) return <div>Loading...</div>;

  return (
    <div>
      {errorLogs.map(log => (
        <div key={log.id}>
          <h3>{log.chapter}</h3>
          <p>{log.mistakeDescription}</p>
        </div>
      ))}
    </div>
  );
}
```

---

## Support

For API support, please contact:
- Email: support@errornotebook.com
- Documentation: https://docs.errornotebook.com

---

**Document Version:** 1.0  
**Last Updated:** 2024
