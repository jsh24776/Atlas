import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

ImageProvider<Object>? coachAvatarImageProvider(
  String? avatarPathOrUrl, {
  String? photoBase64,
}) {
  if (photoBase64 != null && photoBase64.trim().isNotEmpty) {
    try {
      final cleaned = photoBase64.contains(',')
          ? photoBase64.split(',').last
          : photoBase64;
      final bytes = base64Decode(cleaned.trim());
      if (bytes.isNotEmpty) {
        return MemoryImage(bytes);
      }
    } catch (error) {
      debugPrint('Failed to decode coach photoBase64: $error');
    }
  }

  if (avatarPathOrUrl == null || avatarPathOrUrl.trim().isEmpty) return null;
  final trimmed = avatarPathOrUrl.trim();

  if (trimmed.startsWith('data:image/')) {
    try {
      final bytes = base64Decode(trimmed.split(',').last);
      if (bytes.isNotEmpty) {
        return MemoryImage(bytes);
      }
    } catch (error) {
      debugPrint('Failed to decode data URI avatar: $error');
      return null;
    }
  }

  final uri = Uri.tryParse(trimmed);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return NetworkImage(trimmed);
  }

  final file = File(trimmed);
  if (file.existsSync()) {
    return FileImage(file);
  }
  return null;
}

String coachInitials(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'AT';
  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length == 1) {
    return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}
