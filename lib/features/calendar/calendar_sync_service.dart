import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:isar/isar.dart';
import '../../core/env/env_config.dart';
import '../../core/db/isar_service.dart';
import '../../core/db/collections/models.dart';

class CalendarSyncService {
  static final CalendarSyncService _instance = CalendarSyncService._();
  factory CalendarSyncService() => _instance;
  CalendarSyncService._();

  Isar get _db => IsarService.instance.db;

  Future<bool> isConnected() async {
    final settings = await _db.userSettings.where().findFirst();
    return settings?.googleCalendarConnected ?? false;
  }

  Future<void> connect(String refreshToken) async {
    final settings = await _db.userSettings.where().findFirst();
    if (settings != null) {
      settings.googleCalendarConnected = true;
      settings.googleRefreshToken = refreshToken;
      await _db.writeTxn(() => _db.userSettings.put(settings));
    }
  }

  Future<void> disconnect() async {
    final settings = await _db.userSettings.where().findFirst();
    if (settings != null) {
      settings.googleCalendarConnected = false;
      settings.googleRefreshToken = null;
      await _db.writeTxn(() => _db.userSettings.put(settings));
    }
  }

  Future<List<Map<String, dynamic>>> fetchEvents({int daysAhead = 7}) async {
    final settings = await _db.userSettings.where().findFirst();
    if (settings?.googleRefreshToken == null) return [];

    final token = await _getAccessToken(settings!.googleRefreshToken!);
    if (token == null) return [];

    final now = DateTime.now().toUtc().toIso8601String();
    final end = DateTime.now().add(Duration(days: daysAhead)).toUtc().toIso8601String();

    try {
      final response = await http.get(
        Uri.parse('https://www.googleapis.com/calendar/v3/calendars/primary/events?timeMin=$now&timeMax=$end&singleEvents=true&orderBy=startTime'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['items'] as List).cast<Map<String, dynamic>>();
      }
    } catch (_) {}

    return [];
  }

  Future<bool> pushEvent(String title, DateTime start, DateTime end, {String? description}) async {
    final settings = await _db.userSettings.where().findFirst();
    if (settings?.googleRefreshToken == null) return false;

    final token = await _getAccessToken(settings!.googleRefreshToken!);
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse('https://www.googleapis.com/calendar/v3/calendars/primary/events'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'summary': title,
          'description': description ?? '',
          'start': {'dateTime': start.toUtc().toIso8601String(), 'timeZone': 'UTC'},
          'end': {'dateTime': end.toUtc().toIso8601String(), 'timeZone': 'UTC'},
        }),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<String?> _getAccessToken(String refreshToken) async {
    try {
      final response = await http.post(
        Uri.parse('https://oauth2.googleapis.com/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': EnvConfig().googleCalendarClientId,
          'refresh_token': refreshToken,
          'grant_type': 'refresh_token',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['access_token'] as String?;
      }
    } catch (_) {}
    return null;
  }
}
