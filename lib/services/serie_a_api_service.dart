import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:fantaschedina/models/football_data_models.dart';

class SerieAApiService {
  // Serie A competition ID in football-data.org API
  static const int serieACompetitionId = 2019;
  static const String apiKey = "15da3a305c744d5c94a41d01ef8";
  static const String baseUrl = "https://api.football-data.org/v4";

  static Map<String, String> get headers => {
        'X-Auth-Token': apiKey,
        'Content-Type': 'application/json',
      };

  // Get Serie A competition details
  static Future<Competition> getSerieACompetition() async {
    final url = '$baseUrl/competitions/$serieACompetitionId';
    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Competition.fromJson(data);
    } else {
      throw Exception('Failed to load Serie A competition: ${response.statusCode}');
    }
  }

  // Get Serie A teams
  static Future<List<Team>> getSerieATeams() async {
    final url = '$baseUrl/competitions/$serieACompetitionId/teams';
    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> teamsJson = data['teams'];
      return teamsJson.map((json) => Team.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load Serie A teams: ${response.statusCode}');
    }
  }

  // Get Serie A matches
  static Future<List<Match>> getSerieAMatches({String? status, int? matchday}) async {
    String url = '$baseUrl/competitions/$serieACompetitionId/matches';
    
    // Add query parameters if provided
    List<String> queryParams = [];
    if (status != null) queryParams.add('status=$status');
    if (matchday != null) queryParams.add('matchday=$matchday');
    
    if (queryParams.isNotEmpty) {
      url += '?${queryParams.join('&')}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> matchesJson = data['matches'];
      return matchesJson.map((json) => Match.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load Serie A matches: ${response.statusCode}');
    }
  }

  // Get Serie A standings
  static Future<List<Standing>> getSerieAStandings() async {
    final url = '$baseUrl/competitions/$serieACompetitionId/standings';
    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> standingsJson = data['standings'];
      
      // Get the overall standings (first table)
      if (standingsJson.isNotEmpty) {
        final overallStandings = standingsJson[0]['table'];
        return overallStandings.map<Standing>((json) => Standing.fromJson(json)).toList();
      }
      return [];
    } else {
      throw Exception('Failed to load Serie A standings: ${response.statusCode}');
    }
  }

  // Get live Serie A matches
  static Future<List<Match>> getLiveSerieAMatches() async {
    return await getSerieAMatches(status: 'IN_PLAY');
  }

  // Get upcoming Serie A matches
  static Future<List<Match>> getUpcomingSerieAMatches() async {
    return await getSerieAMatches(status: 'SCHEDULED');
  }

  // Get finished Serie A matches
  static Future<List<Match>> getFinishedSerieAMatches() async {
    return await getSerieAMatches(status: 'FINISHED');
  }

  // Get Serie A top scorers
  static Future<List<Scorer>> getSerieATopScorers() async {
    final url = '$baseUrl/competitions/$serieACompetitionId/scorers';
    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> scorersJson = data['scorers'];
      return scorersJson.map((json) => Scorer.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load Serie A top scorers: ${response.statusCode}');
    }
  }

  // Get matches for a specific matchday
  static Future<List<Match>> getSerieAMatchesByMatchday(int matchday) async {
    return await getSerieAMatches(matchday: matchday);
  }

  // Get current matchday
  static Future<int> getCurrentMatchday() async {
    final competition = await getSerieACompetition();
    return competition.currentSeason?.currentMatchday ?? 1;
  }

  // Get team details by ID
  static Future<Team> getTeamById(int teamId) async {
    final url = '$baseUrl/teams/$teamId';
    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Team.fromJson(data);
    } else {
      throw Exception('Failed to load team details: ${response.statusCode}');
    }
  }

  // Get head-to-head data between two teams
  static Future<List<Match>> getHeadToHead(int team1Id, int team2Id, {int limit = 10}) async {
    final url = '$baseUrl/teams/$team1Id/matches?competitions=$serieACompetitionId&limit=$limit';
    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> matchesJson = data['matches'];
      final allMatches = matchesJson.map((json) => Match.fromJson(json)).toList();
      
      // Filter matches that involve both teams
      return allMatches.where((match) {
        return (match.homeTeam.id == team1Id && match.awayTeam.id == team2Id) ||
               (match.homeTeam.id == team2Id && match.awayTeam.id == team1Id);
      }).toList();
    } else {
      throw Exception('Failed to load head-to-head data: ${response.statusCode}');
    }
  }
}