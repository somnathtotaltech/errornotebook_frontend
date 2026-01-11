# Build Runner Fix

## Issue
The build runner was failing due to compilation errors in `retrofit_generator` version 8.2.1:
- "Final variable 'mapperCode' must be assigned before it can be used"
- "A non-null value must be returned since the return type 'bool' doesn't allow null"

These are null-safety bugs in `retrofit_generator` 8.2.1 that are fixed in version 10.x, but version 10.x requires Dart SDK 3.9.0+.

## Root Cause
- Current Dart SDK: 3.8.1
- `retrofit_generator` 8.2.1 has bugs with Dart 3.8.1
- `retrofit_generator` 10.x fixes the bugs but requires Dart 3.9.0+

## Solution
Updated `pubspec.yaml` to require Dart SDK 3.9.0+ and upgraded all code generation packages to compatible versions:

### Updated Dependencies
- **SDK constraint**: `>=3.2.0` → `>=3.9.0` (requires Dart 3.9.0+)
- `retrofit_generator`: `^8.2.1` → `^10.2.1` (fixes compilation errors)
- `build_runner`: `^2.5.4` → `^2.10.4` (compatible with newer build system)
- `json_serializable`: `^6.8.0` → `^6.9.0` (compatible with Dart 3.9.0+)
- `freezed`: `^2.5.0` → `^3.2.4` (compatible with newer build system)
- `freezed_annotation`: `^2.4.1` → `^3.1.0` (compatible with freezed 3.x)
- `hive_generator`: **REMOVED** (not needed - we store JSON maps directly)
- `riverpod_generator`: **REMOVED** (not using @riverpod annotations)

## Steps to Fix

### 1. Upgrade Flutter/Dart SDK
You need to upgrade your Flutter SDK to a version that includes Dart 3.9.0+:

```bash
flutter upgrade
```

Verify the Dart version:
```bash
dart --version
```

You should see Dart 3.9.0 or higher.

### 2. Update Dependencies
```bash
flutter pub get
```

### 3. Clean and Run Code Generation
```bash
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

## Alternative Solution (If You Cannot Upgrade Dart SDK)
If you cannot upgrade to Dart 3.9.0+, you would need to:
1. Manually implement the API services without code generation, OR
2. Use `retrofit_generator` 8.2.1 and manually patch the generated code after each generation

However, upgrading the Dart SDK is the recommended solution as it fixes the root cause.
