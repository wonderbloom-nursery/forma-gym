import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:forma_gym/api.dart';

void main() {
  test('pin debug', () async {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    print('BASE=${ApiConfig.baseUrl}');
    print('KEY_TAIL=${ApiConfig.anonKey.substring(ApiConfig.anonKey.length - 12)}');
    final api = Api();
    try {
      final r = await api.rpc('staff_toggle', {'p_pin': '1234', 'p_member_id': '00000000-0000-0000-0000-000000000000'});
      print('RESULT=$r');
    } on ApiException catch (e) {
      print('ERR code=${e.code} status=${e.status}');
    }
  }, timeout: const Timeout(Duration(seconds: 30)));
}
