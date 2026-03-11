import 'package:turf/firebase_options.dart';
import 'package:turf/screens/auth/checking_auth.dart';
import 'package:turf/screens/routes/routes.dart';
import 'package:turf/screens/user/noti_services.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/theme/theme_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeProvider = ThemeProvider();
  await themeProvider.loadThemePreference();

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyBpp6hITJEdMWL99-nBsX6-jjheCyLTWJw',
        appId: '1:72113182839:web:5b8949e75111050930ce72',
        messagingSenderId: '72113182839',
        projectId: 'turf-549e6',
        authDomain: 'turf-549e6.firebaseapp.com',
        storageBucket: 'turf-549e6.firebasestorage.app',
        // measurementId: 'G-LGVFW65HCV',
      ),
    );
  } else if (defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android) {
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } else if (defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.fuchsia) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  NotiServices().initNotifications();

  Get.config(
    enableLog: false, // Disable logs in release
    defaultTransition: Transition.cupertino,
    defaultOpaqueRoute: true,
  );

  runApp(ChangeNotifierProvider(
    create: (_) => themeProvider,
    child: const MyApp(),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return GetMaterialApp(
      color: Colors.indigo,
      debugShowCheckedModeBanner: false,
      title: 'turf',
      themeMode: themeProvider.themeMode,
      darkTheme: ThemeData.dark(
        useMaterial3: true,
      ).copyWith(
        drawerTheme: DrawerThemeData(
            backgroundColor: Theme.of(context).colorScheme.onSurface),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.tertiary3,
          titleTextStyle: CustomTextStyle.titleMedium(context).copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
            ),
          ),
        ),
        textTheme: GoogleFonts.playTextTheme(),
        scaffoldBackgroundColor: ThemeData.dark()
            .scaffoldBackgroundColor, // This might also cause issues
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.tertiary,
          ),
          hintStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.tertiary,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          border: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.tertiary,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme:
            ElevatedButtonAppTheme.gradientElevatedButtonTheme(),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.all(AppColors.gray),
          trackColor: WidgetStateProperty.all(
            AppColors.tertiary,
          ),
        ),
      ),
      theme: ThemeData.light(
        useMaterial3: true,
      ).copyWith(
        primaryColor: AppColors.tertiary,
        appBarTheme: AppBarTheme(
          titleTextStyle: CustomTextStyle.titleMedium(context).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
            ),
          ),
        ),
        textTheme: GoogleFonts.playTextTheme(),
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.tertiary,
          ),
          hintStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.tertiary,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          border: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.tertiary,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme:
            ElevatedButtonAppTheme.gradientElevatedButtonTheme(),
      ),
      home: const CheckingAuth(),
      getPages: AppRoutes.routes,
      defaultTransition: Transition.cupertino,
      navigatorKey: Get.key,
      enableLog: false,
    );
  }
}
