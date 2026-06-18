import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

class EnvConfig {
  static final EnvConfig _instance = EnvConfig._();
  factory EnvConfig() => _instance;
  EnvConfig._();

  Map<String, dynamic>? _data;

  String get supabaseUrl => _data?['supabase_url'] ?? '';
  String get supabaseAnonKey => _data?['supabase_anon_key'] ?? '';
  String get groqApiKey => _data?['groq_api_key'] ?? '';
  String get groqModel => _data?['groq_model'] ?? 'mixtral-8x7b-32768';
  String get wakeUpTime => _data?['wake_up_time'] ?? '05:00';
  String get googleCalendarClientId => _data?['google_calendar_client_id'] ?? '';

  bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  bool get hasGroq => groqApiKey.isNotEmpty;

  Future<void> load() async {
    try {
      final jsonStr = await rootBundle.loadString('env.json');
      _data = jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (e) {
      try {
        final file = File('env.json');
        if (await file.exists()) {
          final jsonStr = await file.readAsString();
          _data = jsonDecode(jsonStr) as Map<String, dynamic>;
        }
      } catch (_) {}
    }
  }
}
