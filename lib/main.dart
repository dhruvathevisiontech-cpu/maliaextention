
import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'package:maliaextention/apps/routes/app_pages.dart';

import 'package:maliaextention/apps/module/Notification/notification_service.dart';

import 'package:maliaextention/apps/module/Authentication/googleauthcontroller.dart';

import 'package:maliaextention/apps/module/WishlistScreen/wishlist/controller/wishlistcontroller.dart';

import 'package:maliaextention/apps/module/Nointernet/controller/nointernetcontroller.dart';
import 'package:maliaextention/apps/module/Nointernet/view/nointernetview.dart';

const String _appTag = '[APP STARTUP]';

void _log(String message) {
  debugPrint('$_appTag $message');
}

void main() {
  runZonedGuarded<Future<void>>(
        () async {
      WidgetsFlutterBinding.ensureInitialized();

      _log('======================================');
      _log('Malia Extensions application starting.');
      _log('======================================');

      final startupTimer = Stopwatch()..start();

      try {
        // ---------------------------------------
        // 1. Flutter error handling
        // ---------------------------------------

        FlutterError.onError = (FlutterErrorDetails details) {
          FlutterError.presentError(details);

          _log('FLUTTER ERROR: ${details.exception}');

          if (details.stack != null) {
            debugPrintStack(stackTrace: details.stack);
          }
        };

        PlatformDispatcher.instance.onError = (
            Object error,
            StackTrace stack,
            ) {
          _log('PLATFORM ASYNC ERROR: $error');
          debugPrintStack(stackTrace: stack);

          return true;
        };

        _log('Global error handlers configured.');

        // ---------------------------------------
        // 2. Initialize local storage
        // ---------------------------------------

        _log('Initializing GetStorage.');

        final storageTimer = Stopwatch()..start();

        await GetStorage.init();

        storageTimer.stop();

        _log(
          'GetStorage initialized successfully in '
              '${storageTimer.elapsedMilliseconds}ms.',
        );

        // ---------------------------------------
        // 3. Set application orientation
        // ---------------------------------------

        _log('Configuring device orientation.');

        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);

        _log('Portrait orientation configured.');

        // ---------------------------------------
        // 4. Initialize Firebase
        // ---------------------------------------

        _log('Initializing Firebase.');

        final firebaseTimer = Stopwatch()..start();

        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );

        firebaseTimer.stop();

        _log(
          'Firebase initialized successfully in '
              '${firebaseTimer.elapsedMilliseconds}ms.',
        );

        _log('Firebase project: ${Firebase.app().options.projectId}');

        // ---------------------------------------
        // 5. Initialize global controllers
        // ---------------------------------------

        _log('Registering global GetX controllers.');

        // Internet controller is required by the
        // global application builder.

        Get.put(
          Nointernetcontroller(),
          permanent: true,
        );

        _log('Nointernetcontroller registered.');

        // Initialize these controllers only when
        // their respective features are accessed.

        Get.lazyPut<GoogleAuthController>(
              () => GoogleAuthController(),
          fenix: true,
        );

        _log('GoogleAuthController registered lazily.');

        Get.lazyPut<Wishlistcontroller>(
              () => Wishlistcontroller(),
          fenix: true,
        );

        _log('Wishlistcontroller registered lazily.');

        // ---------------------------------------
        // 6. Launch application
        // ---------------------------------------

        _log('Starting Flutter application.');

        startupTimer.stop();

        _log(
          'Critical startup completed in '
              '${startupTimer.elapsedMilliseconds}ms.',
        );

        runApp(const MyApp());

        _log('Malia Extensions application launched.');

        // ---------------------------------------
        // 7. Initialize notifications separately
        // ---------------------------------------

        unawaited(_initializeNotifications());
      } catch (error, stackTrace) {
        startupTimer.stop();

        _log('CRITICAL STARTUP FAILURE: $error');

        debugPrintStack(stackTrace: stackTrace);

        // Show a controlled error screen instead
        // of leaving the user with a blank screen.

        runApp(const StartupFailureApp());
      }
    },
        (error, stackTrace) {
      _log('UNCAUGHT ZONE ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);
    },
  );
}

// ===============================================
// Notification initialization
// ===============================================

Future<void> _initializeNotifications() async {
  _log('Starting notification service initialization.');

  final timer = Stopwatch()..start();

  try {
    await NotificationService.instance.initialize();

    timer.stop();

    _log(
      'Notification service initialized successfully in '
          '${timer.elapsedMilliseconds}ms.',
    );
  } catch (error, stackTrace) {
    timer.stop();

    _log('NOTIFICATION INITIALIZATION FAILED: $error');

    debugPrintStack(stackTrace: stackTrace);

    _log(
      'Application will continue without notification initialization.',
    );
  }
}

// ===============================================
// Main application
// ===============================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    _log('Building GetMaterialApp.');

    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, child) {
        return GetMaterialApp(
          title: 'Malia Extensions',

          debugShowCheckedModeBanner: false,

          defaultTransition: Transition.cupertino,

          transitionDuration: const Duration(milliseconds: 300),

          popGesture: true,

          theme: ThemeData(
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: {
                TargetPlatform.iOS:
                CupertinoPageTransitionsBuilder(),

                TargetPlatform.android:
                CupertinoPageTransitionsBuilder(),
              },
            ),
          ),

          initialRoute: AppPages.INITIAL,

          getPages: AppPages.routes,

          builder: (context, child) {
            final internetController =
            Get.find<Nointernetcontroller>();

            return Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),

                Obx(() {
                  if (internetController.isOffline.value) {
                    return const Positioned.fill(
                      child: Nointernetview(),
                    );
                  }

                  return const SizedBox.shrink();
                }),
              ],
            );
          },
        );
      },
    );
  }
}

// ===============================================
// Controlled startup failure screen
// ===============================================

class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Colors.black,
                  ),

                  SizedBox(height: 24),

                  Text(
                    'Unable to start the application',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),

                  SizedBox(height: 12),

                  Text(
                    'Please try again later or contact support '
                        'if the problem continues.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
