import 'package:flutter_test/flutter_test.dart';
import 'package:hanna_mobile/utils.dart';

void main() {
  test('money and number helpers', () {
    expect(rs(1500), 'Rs 1,500');
    expect(parseNum('2,500'), 2500);
    expect(numText(12.0), '12');
  });
}
