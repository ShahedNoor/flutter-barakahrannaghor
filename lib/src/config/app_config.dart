import 'package:barakahrannaghor/firebase_options.dart';
import '../middleware/dio_logging_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  AppConfig._();
  static late final Dio dio;
  static FirebaseAuth get firebaseAuth => FirebaseAuth.instance;
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static FirebaseStorage get storage => FirebaseStorage.instance;

  static String get baseUrl => _getBaseUrl();

  static Future<void> init() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    firestore.settings = const Settings(persistenceEnabled: true);
    dio = Dio(
      BaseOptions(
        baseUrl: _getBaseUrl(),
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(DioLoggingInterceptor());
  }

  /// Secondary FirebaseAuth instance used only when Admin provisions a new
  /// Member or Chef so the Admin's active session is never signed out.
  static Future<FirebaseAuth> getSecondaryAuth() async {
    const secondaryName = 'admin-provisioner';
    FirebaseApp? existing;
    for (final app in Firebase.apps) {
      if (app.name == secondaryName) {
        existing = app;
        break;
      }
    }
    final app = existing ??
        await Firebase.initializeApp(
          name: secondaryName,
          options: DefaultFirebaseOptions.currentPlatform,
        );
    return FirebaseAuth.instanceFor(app: app);
  }

  static String _getBaseUrl() {
    return dotenv.get(
      'API_BASE_URL',
      fallback: 'https://barakah-rannaghor-web.vercel.app',
    );
  }
}
