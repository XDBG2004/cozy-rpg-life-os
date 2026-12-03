import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Safely connects Firebase + Cloud Firestore offline persistence when
  // configured, or enters Local Demo Mode gracefully if not yet configured.
  final bootstrapState = await FirebaseBootstrap.initialize();

  // Initialize local notifications (active on Android & Windows, safely guarded on Web).
  final notifications = NotificationService();
  await notifications.initialize();

  runApp(
    ProviderScope(
      overrides: [
        firebaseBootstrapProvider.overrideWithValue(bootstrapState),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: const CozyRpgLifeOsApp(),
    ),
  );
}
