import 'package:shared_preferences/shared_preferences.dart';

/// Local settings (login token, cart, address, language, theme...) used to be stored under the
/// original vendor's key prefix "6ammart_". The prefix is now "fasta_"; this moves every old value
/// once, on the first start after updating, so nobody is logged out or loses their cart.
/// Values already saved under the new name win; old keys are removed either way.
Future<void> migrateLegacyPreferenceKeys(SharedPreferences prefs) async {
  const String oldPrefix = '6ammart_';
  const String newPrefix = 'fasta_';
  final List<String> legacyKeys = prefs.getKeys().where((key) => key.startsWith(oldPrefix)).toList();
  for (final String key in legacyKeys) {
    final String newKey = newPrefix + key.substring(oldPrefix.length);
    final Object? value = prefs.get(key);
    if (!prefs.containsKey(newKey) && value != null) {
      if (value is String) {
        await prefs.setString(newKey, value);
      } else if (value is bool) {
        await prefs.setBool(newKey, value);
      } else if (value is int) {
        await prefs.setInt(newKey, value);
      } else if (value is double) {
        await prefs.setDouble(newKey, value);
      } else if (value is List) {
        await prefs.setStringList(newKey, value.map((item) => item.toString()).toList());
      }
    }
    await prefs.remove(key);
  }
}
