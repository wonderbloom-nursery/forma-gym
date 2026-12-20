import 'package:flutter_test/flutter_test.dart';
import 'package:forma_gym/strings.dart';

void main() {
  test('strings switch between Arabic and English', () {
    expect(const S(true).gymOwner, 'صاحب الجيم');
    expect(const S(false).gymOwner, 'Gym owner');
    expect(const S(false).ownerError('bad_credentials'), 'Wrong username or password.');
  });
}
