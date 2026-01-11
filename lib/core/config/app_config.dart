/// Application configuration and environment settings
/// 
/// Manages:
/// - API base URLs (dev/prod)
/// - Environment detection
/// - App-wide configuration constants
class AppConfig {
  // Environment detection
  static const bool _isProduction = bool.fromEnvironment('dart.vm.product');
  
  // API Configuration
  // For Android Emulator: use 10.0.2.2 to access host machine's localhost
  // For Physical Device: use your computer's local IP (e.g., 192.168.1.17)
  // For iOS Simulator: use localhost or 127.0.0.1
  static const String devBaseUrl = 'http://192.168.1.17:8000/api/v1'; // Android Emulator
  // static const String devBaseUrl = 'http://192.168.1.17:8000/api/v1'; // Physical Device
  // static const String devBaseUrl = 'http://localhost:8000/api/v1'; // iOS Simulator
  static const String prodBaseUrl = 'https://api.errornotebook.com/api/v1';
  
  // Get current base URL based on environment
  static String get baseUrl => _isProduction ? prodBaseUrl : devBaseUrl;
  
  // API Timeout Configuration
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);
  
  // Token Configuration
  static const Duration accessTokenExpiry = Duration(hours: 1);
  static const Duration refreshTokenExpiry = Duration(days: 7);
  static const double tokenRefreshThreshold = 0.8; // Refresh at 80% of expiry
  
  // Pagination Defaults
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
  
  // File Upload Limits
  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10MB
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png', 'webp'];
  static const List<String> allowedSolutionTypes = ['jpg', 'jpeg', 'png', 'webp', 'pdf'];
  
  // File Expiration
  static const Duration fileExpirationDuration = Duration(hours: 24); // Files expire after 24 hours if not used
  
  // Static File Serving Endpoints
  // These URLs are returned in API responses and can be accessed directly without authentication
  static String get questionImagesBaseUrl => '$baseUrl/files/questions/';
  static String get solutionFilesBaseUrl => '$baseUrl/files/solutions/';
  static String get questionPapersBaseUrl => '$baseUrl/files/papers/';
  static String get analyticsReportsBaseUrl => '$baseUrl/files/reports/';
  
  // Sync Configuration
  static const Duration backgroundSyncInterval = Duration(minutes: 15);
  
  // Initialize app configuration
  static Future<void> initialize() async {
    // Print configuration for debugging
    print('⚙️ App Config Initialized');
    print('🌐 Base URL: $baseUrl');
    print('🔧 Environment: ${_isProduction ? "Production" : "Development"}');
  }
  
  // Check if running in production
  static bool get isProduction => _isProduction;
  
  // Check if running in development
  static bool get isDevelopment => !_isProduction;
}
