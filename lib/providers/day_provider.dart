import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/date_utils.dart';

/// Provides the current day. It updates at 2am, and when the app comes back
/// to the foreground, because Android stops timers in the background.
final currentDayProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final timer = Timer(getNextDayStart(now).difference(now), ref.invalidateSelf);
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
  });
  return getCurrentDay(now);
});
