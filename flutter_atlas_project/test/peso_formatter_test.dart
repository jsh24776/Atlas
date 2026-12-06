import 'package:atlas/utils/peso_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats peso amounts with thousands separators', () {
    expect(PesoFormatter.format(1235), '₱1,235');
    expect(PesoFormatter.format(212242), '₱212,242');
    expect(PesoFormatter.format(123124), '₱123,124');
    expect(PesoFormatter.format(1234.5), '₱1,235');
  });
}
