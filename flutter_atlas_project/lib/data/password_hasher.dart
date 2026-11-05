import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

String createPasswordSalt() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

String hashPassword(String salt, String password) =>
    sha256.convert(utf8.encode('$salt:$password')).toString();
