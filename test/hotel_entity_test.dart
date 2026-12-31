import 'package:carlton_leisure_app/features/hotel/domain/entities/hotel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cleans HTML from hotel overview while preserving description text', () {
    final hotel = Hotel.fromJson({
      'hotelId': 'HOTEL1',
      'hotelName': 'Sample Hotel',
      'description':
          '<p>A comfortable &amp; welcoming stay.</p><p></p><p>Near the city centre &#8212; book today.</p>',
    });

    expect(
      hotel.description,
      'A comfortable & welcoming stay. Near the city centre — book today.',
    );
    expect(hotel.description, isNot(contains('<')));
    expect(hotel.description, isNot(contains('&amp;')));
  });

  test('cleans HTML from room descriptions too', () {
    final room = HotelRoomType.fromJson({
      'name': 'Standard room',
      'description': '<div>One double bed<br/>Private bathroom</div>',
    });

    expect(room.description, 'One double bed Private bathroom');
  });
}
