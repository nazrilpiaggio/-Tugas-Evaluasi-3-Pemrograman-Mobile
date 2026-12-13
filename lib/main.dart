import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_constants.dart';
import 'config/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/local_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDatabase.init(); // buka database lokal (Hive)
  await Supabase.initialize(url: AppConstants.supabaseUrl, anonKey: AppConstants.supabaseAnonKey);
  runApp(
    DevicePreview(
      // Device Preview aktif saat development dan otomatis mati di release.
      enabled: !kReleaseMode,
      builder: (context) => const VisualSpaceApp(),
    ),
  );
}

class VisualSpaceApp extends StatelessWidget {
  const VisualSpaceApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Visual Space Studio',
        debugShowCheckedModeBanner: false,
        useInheritedMediaQuery: true,
        locale: DevicePreview.locale(context),
        theme: AppTheme.light,
        builder: (context, child) {
          return DevicePreview.appBuilder(
            context,
            Builder(
              builder: (previewContext) {
                final width = MediaQuery.sizeOf(previewContext).width;
                final media = MediaQuery.of(previewContext);
                final textScale = width >= 900
                    ? 1.15
                    : width >= 600
                        ? 1.08
                        : 1.0;

                return MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: ColoredBox(
                    color: const Color(0xFFF7F3F4),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1000),
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
        home: const SplashScreen(),
      );
}
