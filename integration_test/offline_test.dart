import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smpl_tracker/app.dart';
import 'package:smpl_tracker/utils/date_utils.dart';
import 'test_user.dart';

/// Uses the real app and the local Firebase emulators. See docs/06-testing-unit.md
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Wait until [condition] is true. pumpAndSettle cannot wait for Firestore.
  Future<void> waitFor(
    WidgetTester tester,
    bool Function() condition,
    String reason, {
    int seconds = 5,
  }) async {
    for (int i = 0; i < seconds * 10 && !condition(); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(condition(), isTrue, reason: reason);
  }

  bool saysUnsynced(WidgetTester tester) =>
      tester
          .widget<AnimatedOpacity>(find.ancestor(
            of: find.text('Saved on phone'),
            matching: find.byType(AnimatedOpacity),
          ))
          .opacity ==
      1;

  testWidgets('everything works without a connection, then syncs', (tester) async {
    final id = 'user-${DateTime.now().millisecondsSinceEpoch}';
    final user = await signInTestUser(id);
    final firestore = FirebaseFirestore.instance;
    final userDoc = firestore.collection('users').doc(user.uid);
    final today = formatDateForStorage(getCurrentDay());
    final yesterday = formatDateForStorage(addDays(getCurrentDay(), -1));

    await userDoc.collection('habits').doc('run').set({
      'name': 'Run',
      'frequency_type': 'daily',
      'frequency_count': 1,
      'sort_order': 0,
      'created_at': Timestamp.fromDate(addDays(getCurrentDay(), -10)),
      'updated_at': Timestamp.now(),
    });

    await tester.pumpWidget(const ProviderScope(child: SmplTrackerApp()));
    bool sees(String text) => find.text(text).evaluate().isNotEmpty;
    bool seesCheck() => find.byIcon(Icons.check).evaluate().isNotEmpty;
    await waitFor(tester, () => sees('Run'), 'The habit is on the screen');

    await firestore.disableNetwork();

    // The reason that v1 lost offline logs: this read fails, so never read first
    await expectLater(
      userDoc.collection('logs').doc('run_$today').get(),
      throwsA(isA<FirebaseException>()),
    );

    // Log today
    expect(seesCheck(), isFalse);
    await tester.tap(find.text('Run'));
    await waitFor(tester, seesCheck, 'Today is logged without a connection');

    // The message comes only when a sync takes long
    await waitFor(tester, () => saysUnsynced(tester),
        'The app says that the log is only on the phone');

    // Log yesterday from the drawer
    await tester.drag(find.text('Run'), const Offset(-350, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text(formatWeekday(addDays(getCurrentDay(), -1))));
    await waitFor(
      tester,
      () => find.byIcon(Icons.check).evaluate().length >= 2,
      'Yesterday is logged without a connection',
    );

    // Create a habit. The sheet must close and not wait for the server
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Swim');
    await tester.pump();
    await tester.tap(find.text('Save habit'));
    await waitFor(
      tester,
      () => sees('Swim') && !sees('Save habit'),
      'The new habit is on the screen',
    );

    // Nothing is on the server yet
    final serverLogs = userDoc.collection('logs');
    await firestore.enableNetwork();
    await firestore.waitForPendingWrites();
    final synced = await serverLogs.get(const GetOptions(source: Source.server));
    expect(
      synced.docs.map((doc) => doc.id).toSet(),
      {'run_$today', 'run_$yesterday'},
    );
    final habits = await userDoc
        .collection('habits')
        .get(const GetOptions(source: Source.server));
    expect(habits.docs.map((doc) => doc['name']).toSet(), {'Run', 'Swim'});

    await waitFor(tester, () => !saysUnsynced(tester), 'All logs are synced');

    // Remove the log of yesterday without a connection. The drawer is still open
    await firestore.disableNetwork();
    await tester.tap(find.text(formatWeekday(addDays(getCurrentDay(), -1))));
    await waitFor(tester, () => saysUnsynced(tester),
        'The app says that the removal is only on the phone');

    // Delete a habit without a connection. Its logs go too
    await tester.tap(find.text('Swim'));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Swim'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await waitFor(tester, () => !sees('Swim'), 'The habit is gone');

    await firestore.enableNetwork();
    await firestore.waitForPendingWrites();
    final left = await serverLogs.get(const GetOptions(source: Source.server));
    expect(left.docs.map((doc) => doc.id), ['run_$today']);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
