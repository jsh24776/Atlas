import 'dart:io';

import 'package:flutter/painting.dart';

ImageProvider<Object>? coachAvatarImageProvider(String? avatarPath) {
  if (avatarPath == null || avatarPath.isEmpty) return null;

  final uri = Uri.tryParse(avatarPath);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return NetworkImage(avatarPath);
  }
  return FileImage(File(avatarPath));
}
