import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart' show kIsWeb;

// Conditional imports for non-web platforms
import 'dart:io' if (dart.library.html) 'dart_io_stub.dart' as io;
import 'package:googleapis_auth/auth_io.dart' if (dart.library.html) 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:path_provider/path_provider.dart' if (dart.library.html) 'package:path_provider/path_provider.dart' as path;

class GetServiceKey {
  Future<String> getServiceKeyToken() async {
    final scope = [
      'https://www.googleapis.com/auth/userinfo.email',
      'https://www.googleapis.com/auth/firebase.database',
      'https://www.googleapis.com/auth/firebase.messaging',
    ];
    try {
      Map<String, dynamic> credentials;
      
      if (kIsWeb) {
        // Web platform - Try to use googleapis_auth (works on web too)
        try {
          final contents = await rootBundle.loadString('assets/service_account_key.json');
          credentials = jsonDecode(contents) as Map<String, dynamic>;
          print('✅ Loaded service account key from assets (web)');
          
          // Try to generate OAuth token using googleapis_auth (works on web)
          try {
            print('🔑 Generating OAuth token for web...');
            final client = await auth.clientViaServiceAccount(
              auth.ServiceAccountCredentials.fromJson(credentials),
              scope,
            );
            final accessToken = client.credentials.accessToken.data;
            
            if (accessToken.isNotEmpty) {
              print('✅ Successfully retrieved OAuth access token for web (${accessToken.length} characters)');
              return accessToken;
            }
          } catch (authError) {
            print('⚠️ Error generating OAuth token for web: $authError');
            print('⚠️ Trying fallback method...');
          }
          
          // Fallback: Try HTTP-based OAuth token generation
          return await _generateOAuthTokenForWeb(credentials, scope);
        } catch (e) {
          print('❌ Error loading service account key from assets (web): $e');
          return '';
        }
      } else {
        // Mobile/Desktop platform - use file system
        // Try multiple locations for service account key
        final currentDir = io.Directory.current;
        final appDocDir = await path.getApplicationDocumentsDirectory();
        
        // Find project root by looking for pubspec.yaml
        String? projectRoot;
        io.Directory? checkDir = currentDir;
        for (int i = 0; i < 5; i++) {
          final pubspecFile = io.File('${checkDir!.path}/pubspec.yaml');
          if (await pubspecFile.exists()) {
            projectRoot = checkDir.path;
            break;
          }
          checkDir = checkDir.parent;
          if (checkDir.path == checkDir.parent.path) break; // Reached root
        }
        
        List<String> possiblePaths = [
          // 1. Project root (if found)
          if (projectRoot != null) '$projectRoot/service_account_key.json',
          // 2. Assets directory in project root
          if (projectRoot != null) '$projectRoot/assets/service_account_key.json',
          // 3. Current directory
          '${currentDir.path}/service_account_key.json',
          // 4. Assets in current directory
          '${currentDir.path}/assets/service_account_key.json',
          // 5. Parent directory (if current is build dir)
          '${currentDir.path}/../service_account_key.json',
          // 6. Assets in parent directory
          '${currentDir.path}/../assets/service_account_key.json',
          // 7. Two levels up (if in build/app)
          '${currentDir.path}/../../service_account_key.json',
          // 8. Assets two levels up
          '${currentDir.path}/../../assets/service_account_key.json',
          // 9. App documents directory
          '${appDocDir.path}/service_account_key.json',
        ];
        
        // Remove duplicates
        possiblePaths = possiblePaths.toSet().toList();
        
        io.File? foundFile;
        for (var pathStr in possiblePaths) {
          try {
            final file = io.File(pathStr);
            if (await file.exists()) {
              foundFile = file;
              print('✅ Found service account key at: $pathStr');
              break;
            }
          } catch (e) {
            // Continue to next path
          }
        }
        
        // If not found in files, try from assets
        if (foundFile == null) {
          try {
            final contents = await rootBundle.loadString('assets/service_account_key.json');
            credentials = jsonDecode(contents) as Map<String, dynamic>;
            print('✅ Loaded service account key from assets');
          } catch (e) {
            print('⚠️ Service account key not found in assets: $e');
            throw Exception('Service account key file not found in any location.');
          }
        } else {
          final contents = await foundFile.readAsString();
          credentials = jsonDecode(contents) as Map<String, dynamic>;
        }

      }
      
      final client = await auth.clientViaServiceAccount(
        auth.ServiceAccountCredentials.fromJson(credentials),
        scope,
      );
      final accessServerKey = client.credentials.accessToken.data;
      print('✅ Successfully retrieved access token');
      return accessServerKey;
    } catch (e) {
      print('❌ Error retrieving access token: $e');
      return '';
    }
  }

  /// Generate OAuth token for web using HTTP requests (JWT-based)
  /// Note: JWT signing with RS256 is complex and requires proper crypto libraries
  /// For web, better to use FCM Legacy API with server key (which doesn't expire)
  Future<String> _generateOAuthTokenForWeb(
    Map<String, dynamic> credentials,
    List<String> scopes,
  ) async {
    // JWT signing with RS256 requires pointycastle or similar crypto library
    // Proper implementation is complex - better to use FCM Server Key instead
    print('⚠️ OAuth token generation for web not fully implemented');
    print('⚠️ Recommendation: Use FCM Server Key in notification_config.dart');
    print('⚠️ FCM Server Key doesn\'t expire and works on web too');
    return '';
  }
}


