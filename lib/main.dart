import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The settings come from android/app/google-services.json
  await Firebase.initializeApp();
  runApp(const ProviderScope(child: SmplTrackerApp()));
}
