import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'category.dart';
import 'task.dart';

class ApiService {
  static String _baseUrl = 'http://127.0.0.1:8000';
  static final http.Client _client = http.Client();

  static String get baseUrl => _baseUrl;

  // Attempt to load saved server URL from a local file
  static Future<void> loadConfig() async {
    try {
      final file = File('server_config.txt');
      if (await file.exists()) {
        final savedUrl = await file.readAsString();
        if (savedUrl.trim().isNotEmpty) {
          _baseUrl = savedUrl.trim();
        }
      }
    } catch (_) {}
  }

  // Save new server URL
  static Future<void> saveConfig(String url) async {
    // Basic validation to append http:// if missing
    String formattedUrl = url.trim();
    if (!formattedUrl.startsWith('http://') && !formattedUrl.startsWith('https://')) {
      formattedUrl = 'http://$formattedUrl';
    }
    // Remove trailing slash
    if (formattedUrl.endsWith('/')) {
      formattedUrl = formattedUrl.substring(0, formattedUrl.length - 1);
    }

    _baseUrl = formattedUrl;
    try {
      final file = File('server_config.txt');
      await file.writeAsString(_baseUrl);
    } catch (_) {}
  }

  // Check connection status
  static Future<bool> checkConnection() async {
    try {
      // Query categories endpoint as a healthcheck
      final response = await _client.get(
        Uri.parse('$_baseUrl/categories/'),
      ).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // --- CATEGORIES ---
  
  static Future<List<Category>> getCategories() async {
    final response = await _client.get(Uri.parse('$_baseUrl/categories/'));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => Category.fromJson(json)).toList();
    } else {
      throw HttpException('Failed to load categories: ${response.statusCode}');
    }
  }

  static Future<Category> createCategory(String name, String color, String icon) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/categories/'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({
        'name': name,
        'color': color,
        'icon': icon,
      }),
    );
    if (response.statusCode == 201) {
      return Category.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw HttpException('Failed to create category: ${response.body}');
    }
  }

  static Future<void> deleteCategory(int id) async {
    final response = await _client.delete(Uri.parse('$_baseUrl/categories/$id/'));
    if (response.statusCode != 204) {
      throw HttpException('Failed to delete category: ${response.statusCode}');
    }
  }

  // --- TASKS ---

  static Future<List<Task>> getTasks({
    int? categoryId,
    bool? isCompleted,
    String? priority,
    String? search,
    String? ordering,
  }) async {
    // Construct query parameters
    final queryParams = <String, String>{};
    if (categoryId != null) {
      queryParams['category'] = categoryId.toString();
    }
    if (isCompleted != null) {
      queryParams['is_completed'] = isCompleted.toString();
    }
    if (priority != null && priority != 'all') {
      queryParams['priority'] = priority;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (ordering != null && ordering.isNotEmpty) {
      queryParams['ordering'] = ordering;
    }

    final uri = Uri.parse('$_baseUrl/tasks/').replace(queryParameters: queryParams);
    final response = await _client.get(uri);
    
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => Task.fromJson(json)).toList();
    } else {
      throw HttpException('Failed to load tasks: ${response.statusCode}');
    }
  }

  static Future<Task> createTask(Task task) async {
    final payload = task.toJson();
    payload.remove('id'); // Let backend auto-assign ID
    
    final response = await _client.post(
      Uri.parse('$_baseUrl/tasks/'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(payload),
    );
    if (response.statusCode == 201) {
      return Task.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw HttpException('Failed to create task: ${response.body}');
    }
  }

  static Future<Task> updateTask(Task task) async {
    final response = await _client.put(
      Uri.parse('$_baseUrl/tasks/${task.id}/'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(task.toJson()),
    );
    if (response.statusCode == 200) {
      return Task.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw HttpException('Failed to update task: ${response.body}');
    }
  }

  static Future<void> deleteTask(int id) async {
    final response = await _client.delete(Uri.parse('$_baseUrl/tasks/$id/'));
    if (response.statusCode != 204) {
      throw HttpException('Failed to delete task: ${response.statusCode}');
    }
  }
}
