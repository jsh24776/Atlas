import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/atlas_models.dart';

class ClientRosterRepository {
  static const _storageKey = 'atlas_client_roster_v1';

  Future<List<Client>?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(_storageKey);
    if (stored == null) return null;

    final decoded = jsonDecode(stored) as List<dynamic>;
    return decoded
        .map((item) => Client.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(List<Client> clients) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(clients.map((client) => client.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Could not save the client roster on this device.');
    }
  }
}
