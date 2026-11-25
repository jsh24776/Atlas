import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/atlas_models.dart';

class ClientRosterRepository {
  static const _storageKey = 'atlas_client_roster_v1';
  static const _seededClientIds = {'c1', 'c2', 'c3', 'c4', 'c5'};

  Future<List<Client>?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(_storageKey);
    if (stored == null) return null;

    final decoded = jsonDecode(stored) as List<dynamic>;
    return decoded
        .map((item) => Client.fromJson(item as Map<String, dynamic>))
        .where((client) => !_seededClientIds.contains(client.id))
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
