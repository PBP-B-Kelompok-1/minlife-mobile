import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/modules/users/models/user_models.dart';

void main() {
  test('zen points is null when the API omits it', () {
    final profile = UserProfile.fromJson({'id': 'user-id', 'username': 'nara'});

    expect(profile.zenPoints, isNull);
  });

  test('parses zen points when the API provides it', () {
    final profile = UserProfile.fromJson({
      'id': 'user-id',
      'username': 'nara',
      'zen_points': 42,
    });

    expect(profile.zenPoints, 42);
  });
}
