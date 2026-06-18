import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/env/env_config.dart';

class GroqService {
  static final GroqService _instance = GroqService._();
  factory GroqService() => _instance;
  GroqService._();

  bool get isAvailable => EnvConfig().hasGroq;

  Future<String> _callGroq(String prompt) async {
    final config = EnvConfig();
    if (!config.hasGroq) return '';

    final response = await http.post(
      Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
      headers: {
        'Authorization': 'Bearer ${config.groqApiKey}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': config.groqModel,
        'messages': [
          {
            'role': 'system',
            'content': 'You are a productivity assistant. Parse user input and return JSON only. No explanations.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.1,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] as String;
    }
    return '';
  }

  Future<Map<String, dynamic>> parseQuickAdd(String text) async {
    final prompt = '''
Parse this text and return JSON with:
{
  "type": "task|event|reminder|habit|text",
  "title": "the main text",
  "dueDate": "ISO date string or null",
  "dueTime": "HH:MM or null",
  "priority": "low|medium|high",
  "reminder": true/false
}
Text: "$text"
''';
    final result = await _callGroq(prompt);
    if (result.isEmpty) return {'type': 'text', 'title': text};
    try {
      return jsonDecode(result) as Map<String, dynamic>;
    } catch (_) {
      return {'type': 'text', 'title': text};
    }
  }

  Future<String> generateDailySummary(String dayData) async {
    final prompt = '''
Based on this day's data, write a 2-sentence summary:
$dayData
Return only the summary text.
''';
    return await _callGroq(prompt);
  }

  Future<List<Map<String, dynamic>>> suggestWeeklySchedule(List<Map<String, dynamic>> tasks) async {
    final prompt = '''
Given these tasks with due dates, suggest a weekly schedule.
Return JSON array: [{"day": "Monday", "time": "09:00", "taskTitle": "...", "duration": 60}]
Tasks: ${jsonEncode(tasks)}
''';
    final result = await _callGroq(prompt);
    if (result.isEmpty) return [];
    try {
      return (jsonDecode(result) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }
}
