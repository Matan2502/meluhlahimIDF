// Widget smoke tests for shared UI components (no Firebase required).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meluhlahim_idf/core/theme/app_theme.dart';
import 'package:meluhlahim_idf/shared/domain/entities/location_entity.dart';
import 'package:meluhlahim_idf/shared/presentation/widgets/status_dot.dart';
import 'package:meluhlahim_idf/shared/presentation/widgets/verified_badge.dart';
import 'package:meluhlahim_idf/shared/presentation/widgets/vote_buttons.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.dark,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  testWidgets('StatusDot renders for each status', (tester) async {
    for (final s in LocationStatus.values) {
      await tester.pumpWidget(_wrap(StatusDot(status: s)));
      expect(find.byType(StatusDot), findsOneWidget);
    }
  });

  testWidgets('RankBadge shows the rank name', (tester) async {
    await tester.pumpWidget(_wrap(const RankBadge(rank: 'לוחם', points: 120)));
    expect(find.text('לוחם'), findsOneWidget);
  });

  testWidgets('VoteButtons shows counts and fires callback', (tester) async {
    int? voted;
    await tester.pumpWidget(_wrap(
      VoteButtons(upvotes: 3, downvotes: 1, onVote: (v) => voted = v),
    ));
    expect(find.text('3'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.thumb_up));
    expect(voted, 1);
  });

  testWidgets('LocationStatus label extension is Hebrew', (tester) async {
    expect(LocationStatus.clean.label, 'נקי');
    expect(LocationStatus.active.label, 'מ"צ פעיל');
  });
}
