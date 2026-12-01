import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/snackbar/app_snackbar.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';

void main() {
  testWidgets('AppSnackbar shows text and hides after duration', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => AppSnackbar.show(
              context: context,
              text: 'hello',
              type: SnackBarType.info,
            ),
            child: const Text('tap'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('tap'));
    await tester.pump();
    expect(find.text('hello'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('hello'), findsNothing);
  });
}
