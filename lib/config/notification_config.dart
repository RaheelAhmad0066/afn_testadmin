/// Notification Configuration
/// Yahan FCM Server Key set karein (FCM Legacy API ke liye)
class NotificationConfig {
  // FCM Server Key (Firebase Console > Project Settings > Cloud Messaging > Server Key)
  static const String fcmServerKey = 'YOUR_FCM_SERVER_KEY_HERE';
  
  /// Get FCM Server Key (with validation)
  /// Returns null if key is not configured properly
  static String? getServerKey() {
    // Check if key is set (not the default placeholder)
    if (fcmServerKey.isEmpty || 
        fcmServerKey == 'YOUR_FCM_SERVER_KEY_HERE' ||
        fcmServerKey.length < 20) {
      return null;
    }
    
    // Validate: OAuth token format detect karein (ya29.c... format)
    // Agar OAuth token hai to null return karein (ye FCM Server Key nahi hai)
    if (fcmServerKey.startsWith('ya29.') || fcmServerKey.startsWith('ya29.c.')) {
      print('❌ Error: FCM Server Key field mein OAuth token paste ho gaya hai!');
      return null; // OAuth token ko FCM Server Key ki tarah use nahi karna
    }
    
    // Additional validation: Check if it looks like a valid FCM key
    // FCM keys usually start with 'AAAA' or contain ':' character
    if (!fcmServerKey.contains(':') && !fcmServerKey.startsWith('AAAA')) {
      print('⚠️ Warning: FCM Server Key format might be incorrect');
    }
    
    return fcmServerKey;
  }
  
  /// Check if FCM Server Key is configured
  static bool isConfigured() {
    return getServerKey() != null;
  }
  
  /// Get configuration status message (for debugging)
  static String getStatusMessage() {
    if (!isConfigured()) {
      return '❌ FCM Server Key not configured!';
    }
    return '✅ FCM Server Key is configured';
  }
}
