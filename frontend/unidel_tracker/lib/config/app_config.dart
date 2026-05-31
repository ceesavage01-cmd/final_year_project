/// Configuration constants for the UNIDEL Activity Tracker application

class AppConfig {
  // API Configuration
  static const String API_BASE_URL = 'http://127.0.0.1:5000'; // Override with --dart-define=API_BASE_URL=...
  static const String API_KEY = '';
  static const String API_VERSION = 'v1';
  
  // Tracking Configuration
  static const int POLLING_INTERVAL_NORMAL = 5; // seconds
  static const int POLLING_INTERVAL_LOW_BATTERY = 15; // seconds
  static const int BATTERY_THRESHOLD = 15; // percentage
  
  // Location Accuracy
  static const double LOCATION_ACCURACY_THRESHOLD = 50.0; // meters
  static const double MIN_DISTANCE_DELTA = 5.0; // meters between points
  
  // Database Configuration
  static const String DATABASE_NAME = 'unidel_tracker.db';
  static const int DATABASE_VERSION = 1;
  
  // Session Configuration
  static const int SESSION_TIMEOUT = 1800000; // 30 minutes in ms
  static const int SYNC_BATCH_SIZE = 50; // points per batch
  static const int MAX_SYNC_RETRIES = 3;
  
  // Geofence Configuration (UNIDEL Sports Complex - Agbor)
  static const double GEOFENCE_CENTER_LAT = 5.6650;
  static const double GEOFENCE_CENTER_LNG = 6.1995;
  
  static const List<Map<String, double>> GEOFENCE_POLYGON = [
    {'lat': 5.6700, 'lng': 6.1940}, // NW - Top Left
    {'lat': 5.6700, 'lng': 6.2050}, // NE - Top Right
    {'lat': 5.6600, 'lng': 6.2050}, // SE - Bottom Right
    {'lat': 5.6600, 'lng': 6.1940}, // SW - Bottom Left
  ];
  
  // UI Configuration
  static const String APP_NAME = 'UNIDEL Activity Tracker';
  static const String APP_VERSION = '1.0.0';
  
  // Feature Flags
  static const bool ENABLE_BACKGROUND_TRACKING = true;
  static const bool ENABLE_OFFLINE_MODE = true;
  static const bool ENABLE_ANALYTICS = true;
  static const bool ENABLE_CRASH_REPORTING = true;
  
  // Logging
  static const bool DEBUG_MODE = true;
  static const int LOG_RETENTION_DAYS = 7;
  
  // Data Retention
  static const int KEEP_LOCAL_DATA_DAYS = 30;
  static const int MAX_QUEUE_SIZE = 1000;
  
  // API Endpoints
  static String getApiUrl(String endpoint) {
    return '$API_BASE_URL/api/$endpoint';
  }
  
  static String getAdminUrl() {
    return '$API_BASE_URL/admin/map';
  }
}

/// App environment configuration
enum Environment {
  development,
  staging,
  production,
}

class EnvironmentConfig {
  static Environment currentEnvironment = Environment.development;
  
  static String getEnvironmentName() {
    switch (currentEnvironment) {
      case Environment.development:
        return 'Development';
      case Environment.staging:
        return 'Staging';
      case Environment.production:
        return 'Production';
    }
  }
  
  static bool isDevelopment() => currentEnvironment == Environment.development;
  static bool isStaging() => currentEnvironment == Environment.staging;
  static bool isProduction() => currentEnvironment == Environment.production;
}

/// Notification constants
class NotificationConfig {
  static const String LOW_BATTERY_TITLE = 'Low Battery';
  static const String LOW_BATTERY_MESSAGE = 'Battery at ${AppConfig.BATTERY_THRESHOLD}%. Switching to battery saver mode.';
  
  static const String SYNC_FAILED_TITLE = 'Sync Failed';
  static const String SYNC_FAILED_MESSAGE = 'Could not sync your data. It will retry when online.';
  
  static const String SESSION_PAUSED_TITLE = 'Session Paused';
  static const String SESSION_PAUSED_MESSAGE = 'Your activity tracking has been paused.';
  
  static const String GEOFENCE_EXIT_TITLE = 'Outside Zone';
  static const String GEOFENCE_EXIT_MESSAGE = 'You are outside the tracked zone.';
}

/// Error messages
class ErrorMessages {
  static const String LOCATION_PERMISSION_DENIED = 'Location permission required for tracking.';
  static const String LOCATION_SERVICE_DISABLED = 'Please enable location services.';
  static const String NETWORK_ERROR = 'Network connection error.';
  static const String SYNC_ERROR = 'Failed to sync data to cloud.';
  static const String DATABASE_ERROR = 'Database error occurred.';
  static const String INVALID_SESSION = 'Invalid session ID.';
  static const String SESSION_EXPIRED = 'Session has expired.';
  static const String SERVER_ERROR = 'Server error. Please try again later.';
}

/// Success messages
class SuccessMessages {
  static const String TRACKING_STARTED = 'Activity tracking started.';
  static const String TRACKING_STOPPED = 'Activity tracking stopped.';
  static const String SYNC_COMPLETED = 'Your data has been synced successfully.';
  static const String SESSION_SAVED = 'Session saved locally.';
  static const String PROFILE_UPDATED = 'Profile updated successfully.';
}
