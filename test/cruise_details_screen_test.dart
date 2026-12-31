import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise.dart';
import 'package:carlton_leisure_app/features/cruise/presentation/screens/cruise_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows expandable day-by-day sailing details', (tester) async {
    final cruise = Cruise.fromJson({
      'Id': 'cruise-1',
      'Title': 'Mediterranean Escape',
      'Itinerary': [
        {
          'Day': 1,
          'Port': 'Barcelona',
          'Country': 'Spain',
          'Arrives': '08:00',
          'Departs': '18:00',
          'Activity': 'Explore the old town.',
          'Highlights': ['Historic centre'],
          'PortSummary': 'A Mediterranean port city.',
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(home: CruiseDetailsScreen(cruise: cruise)),
    );
    await tester.scrollUntilVisible(
      find.text('Day 1 · Barcelona'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Detailed Sailing Schedule (1 day)'), findsOneWidget);
    expect(find.text('Spain · Arrives 08:00 · Departs 18:00'), findsOneWidget);

    await tester.tap(find.text('Day 1 · Barcelona'));
    await tester.pumpAndSettle();

    expect(find.text('Explore the old town.'), findsOneWidget);
    expect(find.text('A Mediterranean port city.'), findsOneWidget);
    expect(find.text('Historic centre'), findsOneWidget);
  });
}
