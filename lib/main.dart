import 'dart:async';
import 'dart:ui' as ui;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'src/imports/core_imports.dart';
import 'src/imports/packages_imports.dart';
import 'src/app.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}


Future<void> main() async {
  await runZonedGuarded(_bootstrap, (error, stackTrace) {
    AppLogger.error(
      'Unhandled asynchronous error',
      error: error,
      stackTrace: stackTrace,
      category: LogCategory.app,
    );
  });
}

Future<void> _bootstrap() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  FlutterError.onError = (details) {
    AppLogger.error(
      'Flutter framework error',
      error: details.exception,
      stackTrace: details.stack ?? StackTrace.current,
      category: LogCategory.app,
      context: {'library': details.library ?? 'unknown'},
    );
    FlutterError.presentError(details);
  };

  ui.PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLogger.error(
      'Unhandled platform error',
      error: error,
      stackTrace: stackTrace,
      category: LogCategory.app,
    );
    return false;
  };

  AppLogger.info('Application bootstrap started', category: LogCategory.app);

  await EasyLocalization.ensureInitialized();
  await dotenv.load(fileName: '.env', isOptional: true);

  await AppConfig.init();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  AppLogger.success(
    'Application configuration initialized',
    category: LogCategory.backend,
  );

  runApp(
    const LocalizationWrapper(
      child: StateWrapper(
        child: App(),
    ),
    ),
  );

  AppLogger.success('Application started', category: LogCategory.app);
}
