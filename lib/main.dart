import 'dart:async';
import 'package:maliaextention/apps/module/Notification/notification_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:maliaextention/apps/module/Authentication/googleauthcontroller.dart';
import 'package:maliaextention/apps/module/WishlistScreen/wishlist/controller/wishlistcontroller.dart';
import 'package:maliaextention/apps/module/Nointernet/controller/nointernetcontroller.dart';
import 'package:maliaextention/apps/module/Nointernet/view/nointernetview.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Initialize Firebase Cloud Messaging.
  await NotificationService.instance.initialize();
  Get.put(Wishlistcontroller(), permanent: true);
  Get.put(GoogleAuthController(), permanent: true);
  Get.put(Nointernetcontroller(), permanent: true);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, child) {
        return GetMaterialApp(
          title: "PTJ-Arena",
          defaultTransition: Transition.cupertino,
          transitionDuration: const Duration(milliseconds: 300),
          popGesture: true,
          theme: ThemeData(
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: {
                TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                TargetPlatform.android: CupertinoPageTransitionsBuilder(),
              },
            ),
          ),
          debugShowCheckedModeBanner: false,
          initialRoute: AppPages.INITIAL,
          getPages: AppPages.routes,
          builder: (context, child) {
            final internetController = Get.find<Nointernetcontroller>();
            return Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),
                Obx(() {
                  if (internetController.isOffline.value) {
                    return const Positioned.fill(child: Nointernetview());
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
