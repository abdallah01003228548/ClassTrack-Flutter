import 'package:classtrack/app.dart';
import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/firebase_options.dart';
import 'package:classtrack/feature/auth/data/repo/auth_repo_imp.dart';
import 'package:classtrack/feature/classes/data/repo/class_repo_imp.dart';
import 'package:classtrack/feature/attendance/data/repo/location_repo_imp.dart';
import 'package:classtrack/feature/attendance/data/repo/session_repo_imp.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.apiKey == 'REPLACE_ME') {
      throw StateError(
        'Firebase is not configured yet (firebase_options.dart still '
        'contains REPLACE_ME values).',
      );
    }
    await Firebase.initializeApp(options: options);
    runApp(
      ClassTrackApp(
        authRepository: FirebaseAuthRepository(),
        classRepository: FirebaseClassRepository(),
        sessionRepository: FirebaseSessionRepository(),
        locationRepository: const GeolocatorLocationRepository(),
      ),
    );
  } catch (e) {
    runApp(FirebaseSetupErrorApp(error: e.toString()));
  }
}

/// Shown when Firebase cannot start, with Arabic setup instructions so the
/// project owner can finish the one-time FlutterFire configuration.
class FirebaseSetupErrorApp extends StatelessWidget {
  const FirebaseSetupErrorApp({super.key, required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClassTrack',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Scaffold(
        appBar: AppBar(title: const Text('ClassTrack')),
        body: SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 64,
                  color: AppColors.warning,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Firebase غير مهيأ بعد',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'التطبيق يحتاج ربط مشروع Firebase مرة واحدة قبل '
                  'التشغيل. نفّذ الخطوات التالية على الكمبيوتر:',
                  style: TextStyle(color: AppColors.muted, height: 1.6),
                ),
                const SizedBox(height: 16),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '1. افتح الطرفية (Terminal) داخل مجلد مشروع '
                          'ClassTrack-Flutter.',
                          style: TextStyle(height: 1.6),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '2. سجّل الدخول إلى Firebase بالأمر: '
                          'firebase login',
                          style: TextStyle(height: 1.6),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '3. شغّل الأمر: flutterfire configure واختر '
                          'مشروع Firebase الخاص بك ومنصة Android.',
                          style: TextStyle(height: 1.6),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '4. تأكد أن ملف google-services.json موجود '
                          'داخل مجلد android/app وأن ملف '
                          'firebase_options.dart تم تحديثه تلقائيًا.',
                          style: TextStyle(height: 1.6),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '5. أعد تشغيل التطبيق بالكامل (إيقاف ثم تشغيل) '
                          'وليس Hot Reload فقط.',
                          style: TextStyle(height: 1.6),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'تفاصيل الخطأ: $error',
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
