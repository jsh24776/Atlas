import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AtlasAppException implements Exception {
  final String message;
  final String? code;
  final String? field;

  const AtlasAppException(this.message, {this.code, this.field});

  @override
  String toString() => message;
}

class FirebaseErrorMapper {
  FirebaseErrorMapper._();

  static String map(Object error, {StackTrace? stackTrace}) {
    debugPrint('Atlas Firebase/App error: $error');
    if (stackTrace != null) {
      debugPrint('$stackTrace');
    }

    if (error is AtlasAppException) {
      return error.message;
    }

    if (error is FirebaseAuthException) {
      return _mapCode(error.code);
    }

    if (error is FirebaseException) {
      return _mapCode(error.code);
    }

    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Invalid input provided.';
    }

    if (error is StateError) {
      return error.message;
    }

    return 'An unexpected error occurred ($error). Please try again.';
  }

  static String _mapCode(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already taken';
      case 'invalid-email':
        return 'Please enter a valid email address';
      case 'weak-password':
        return 'Password is too weak (use at least 8 characters)';
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
        return 'Incorrect email or password';
      case 'user-disabled':
        return 'This account has been deactivated';
      case 'network-request-failed':
        return 'No internet connection. Please try again';
      case 'permission-denied':
        return "You don't have permission to do this";
      case 'unavailable':
        return 'Service temporarily unavailable. Please try again ($code)';
      default:
        return 'Something went wrong. Please try again. ($code)';
    }
  }
}

