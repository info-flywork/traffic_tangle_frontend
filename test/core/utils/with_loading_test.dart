import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/dialogs/widgets/loading_dialog.dart';
import 'package:traffic_tangle/core/utils/extensions/future_extensions.dart';

void main() {
  Future<BuildContext> pump(WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    return ctx;
  }

  testWidgets('hızlı iş: yükleniyor penceresi hiç açılmaz', (tester) async {
    final context = await pump(tester);
    final done = Completer<int>();
    final result = done.future.withLoading(context);
    await tester.pump(const Duration(milliseconds: 100));
    done.complete(1);
    expect(await result, 1);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LoadingDialog), findsNothing);
  });

  testWidgets('yavaş iş: 200 ms sonra açılır, bitince hemen kapanır', (
    tester,
  ) async {
    final context = await pump(tester);
    final done = Completer<int>();
    final result = done.future.withLoading(context);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(LoadingDialog), findsOneWidget);
    done.complete(2);
    expect(await result, 2);
    await tester.pumpAndSettle();
    expect(find.byType(LoadingDialog), findsNothing);
  });
}
