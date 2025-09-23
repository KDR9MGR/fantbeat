import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // API key from the Python code
  static const String apiKey = "15da3a305c744d5c94a41d01ef8";
  static const String baseUrl = "https://api.football-data.org/v4";

  // Headers for football API requests
  static Map<String, String> get footballApiHeaders => {
        'X-Auth-Token': apiKey,
        'Content-Type': 'application/json',
      };

  // Headers for your authentication API (assuming you have one)
  static Map<String, String> get authHeaders => {
        'Content-Type': 'application/json',
      };

  // Get competitions from the football API
  static Future<Map<String, dynamic>> getCompetitions() async {
    final url = '$baseUrl/competitions';
    final response = await http.get(
      Uri.parse(url),
      headers: footballApiHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 403) {
      throw Exception('Access denied. Check if the API key is valid.');
    } else {
      throw Exception(
          'Failed to load competitions. Status code: ${response.statusCode}');
    }
  }

  // Get a specific competition by ID
  static Future<Map<String, dynamic>> getCompetition(int competitionId) async {
    final url = '$baseUrl/competitions/$competitionId';
    final response = await http.get(
      Uri.parse(url),
      headers: footballApiHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
          'Failed to load competition. Status code: ${response.statusCode}');
    }
  }

  // Get teams for a specific competition
  static Future<Map<String, dynamic>> getTeamsForCompetition(
      int competitionId) async {
    final url = '$baseUrl/competitions/$competitionId/teams';
    final response = await http.get(
      Uri.parse(url),
      headers: footballApiHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
          'Failed to load teams. Status code: ${response.statusCode}');
    }
  }

  // Get matches for a specific competition
  static Future<Map<String, dynamic>> getMatchesForCompetition(
      int competitionId) async {
    final url = '$baseUrl/competitions/$competitionId/matches';
    final response = await http.get(
      Uri.parse(url),
      headers: footballApiHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(
          'Failed to load matches. Status code: ${response.statusCode}');
    }
  }

  // Get standings for a specific competition
  static Future<Map<String, dynamic>> getStandingsForCompetition(
      int competitionId) async {
    final url = '$baseUrl/competitions/$competitionId/standings';
    final response = await http.get(
      Uri.parse(url),
      headers: footballApiHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 403) {
      throw Exception('Access denied. Check if the API key is valid for standings.');
    } else if (response.statusCode == 400) {
      throw Exception('Bad request. Competition may not have standings available.');
    } else {
      throw Exception(
          'Failed to load standings. Status code: ${response.statusCode}');
    }
  }
}
