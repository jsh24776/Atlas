import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gym_account.dart';
import '../models/subscription_payment.dart';

class MockRegistrationRepository {
  static const _storageKey = 'atlas_registration_v1';

  Future<
      ({
        List<GymRecord> gyms,
        List<AtlasAccount> accounts,
        List<SubscriptionPaymentRecord> payments,
      })> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(_storageKey);
    if (stored == null) {
      return (
        gyms: <GymRecord>[],
        accounts: <AtlasAccount>[],
        payments: <SubscriptionPaymentRecord>[],
      );
    }

    final data = jsonDecode(stored) as Map<String, dynamic>;
    final gyms = (data['gyms'] as List<dynamic>)
        .map((item) => GymRecord.fromJson(item as Map<String, dynamic>))
        .toList();
    final accounts = (data['accounts'] as List<dynamic>)
        .map((item) => AtlasAccount.fromJson(item as Map<String, dynamic>))
        .toList();
    final payments = (data['payments'] as List<dynamic>? ?? [])
        .map((item) =>
            SubscriptionPaymentRecord.fromJson(item as Map<String, dynamic>))
        .toList();
    return (gyms: gyms, accounts: accounts, payments: payments);
  }

  Future<void> save({
    required List<GymRecord> gyms,
    required List<AtlasAccount> accounts,
    required List<SubscriptionPaymentRecord> payments,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode({
        'gyms': gyms.map((gym) => gym.toJson()).toList(),
        'accounts': accounts.map((account) => account.toJson()).toList(),
        'payments': payments.map((payment) => payment.toJson()).toList(),
      }),
    );
    if (!saved) {
      throw StateError('Could not save gym registration on this device.');
    }
  }
}
