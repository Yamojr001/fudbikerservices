import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fud_core/fud_core.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('FudSosButton requires explicit confirmation before firing SOS callback', (tester) async {
    var sosTriggered = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: FudTheme.light(),
        home: Scaffold(
          body: Center(
            child: FudSosButton(
              onConfirmedSos: () async {
                sosTriggered = true;
              },
            ),
          ),
        ),
      ),
    );

    // First tap opens confirmation dialog — must NOT fire yet
    await tester.tap(find.text('Security SOS'));
    await tester.pumpAndSettle();
    expect(sosTriggered, isFalse);
    expect(find.text('Alert FUD Security Division?'), findsOneWidget);

    // Cancel leaves sosTriggered false
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(sosTriggered, isFalse);

    // Confirm triggers callback
    await tester.tap(find.text('Security SOS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send SOS Now'));
    await tester.pumpAndSettle();
    expect(sosTriggered, isTrue);
  });

  testWidgets('FudStateView renders error message and invokes retry button', (tester) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: FudTheme.light(),
        home: Scaffold(
          body: FudStateView.error(
            message: 'Campus network timed out',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('Campus network timed out'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });
}
