import 'package:fantaschedina/models/football_data_models.dart';
import 'package:fantaschedina/services/api_service.dart';

class FootballApiProvider {
  // Get all competitions
  static Future<List<Competition>> getCompetitions() async {
    try {
      final response = await ApiService.getCompetitions();
      final List<dynamic> competitionsJson = response['competitions'];
      return competitionsJson
          .map((json) => Competition.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to load competitions: $e');
    }
  }

  // Get a specific competition by ID
  static Future<Competition> getCompetition(int competitionId) async {
    try {
      final response = await ApiService.getCompetition(competitionId);
      return Competition.fromJson(response);
    } catch (e) {
      throw Exception('Failed to load competition: $e');
    }
  }

  // Get teams for a specific competition
  static Future<List<Team>> getTeamsForCompetition(int competitionId) async {
    try {
      final response = await ApiService.getTeamsForCompetition(competitionId);
      final List<dynamic> teamsJson = response['teams'];
      return teamsJson.map((json) => Team.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load teams: $e');
    }
  }

  // Get matches for a specific competition
  static Future<List<Match>> getMatchesForCompetition(int competitionId) async {
    try {
      final response = await ApiService.getMatchesForCompetition(competitionId);
      final List<dynamic> matchesJson = response['matches'];
      return matchesJson.map((json) => Match.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load matches: $e');
    }
  }

  // Get upcoming matches (next 7 days) for a specific competition
  static Future<List<Match>> getUpcomingMatches(int competitionId) async {
    try {
      final response = await ApiService.getMatchesForCompetition(competitionId);
      final List<dynamic> matchesJson = response['matches'];
      final List<Match> allMatches =
          matchesJson.map((json) => Match.fromJson(json)).toList();

      // Filter for upcoming matches (status: SCHEDULED) in the next 7 days
      final now = DateTime.now();
      final nextWeek = now.add(Duration(days: 7));

      return allMatches.where((match) {
        final matchDate = DateTime.parse(match.utcDate);
        return match.status == 'SCHEDULED' &&
            matchDate.isAfter(now) &&
            matchDate.isBefore(nextWeek);
      }).toList();
    } catch (e) {
      throw Exception('Failed to load upcoming matches: $e');
    }
  }

  // Get live matches for a specific competition
  static Future<List<Match>> getLiveMatches(int competitionId) async {
    try {
      final response = await ApiService.getMatchesForCompetition(competitionId);
      final List<dynamic> matchesJson = response['matches'];
      final List<Match> allMatches =
          matchesJson.map((json) => Match.fromJson(json)).toList();

      // Filter for live matches (status: IN_PLAY or PAUSED)
      return allMatches.where((match) {
        return match.status == 'IN_PLAY' || match.status == 'PAUSED';
      }).toList();
    } catch (e) {
      throw Exception('Failed to load live matches: $e');
    }
  }

  // Get finished matches for a specific competition
  static Future<List<Match>> getFinishedMatches(int competitionId) async {
    try {
      final response = await ApiService.getMatchesForCompetition(competitionId);
      final List<dynamic> matchesJson = response['matches'];
      final List<Match> allMatches =
          matchesJson.map((json) => Match.fromJson(json)).toList();

      // Filter for finished matches (status: FINISHED)
      return allMatches.where((match) {
        return match.status == 'FINISHED';
      }).toList();
    } catch (e) {
      throw Exception('Failed to load finished matches: $e');
    }
  }

  // Get future matches for specific matchdays
  static Future<List<Match>> getFutureMatches(int competitionId,
      {int? startMatchday}) async {
    try {
      // Get all matches for the competition
      final response = await ApiService.getMatchesForCompetition(competitionId);
      final List<dynamic> matchesJson = response['matches'];
      final List<Match> allMatches =
          matchesJson.map((json) => Match.fromJson(json)).toList();

      // If no startMatchday is provided, determine it from upcoming matches
      if (startMatchday == null) {
        final upcomingMatches = await getUpcomingMatches(competitionId);
        if (upcomingMatches.isNotEmpty) {
          startMatchday = upcomingMatches[0].matchday + 1;
        } else {
          // If no upcoming matches, use the next available matchday
          allMatches.sort((a, b) => a.matchday.compareTo(b.matchday));
          final currentOrLastMatchday =
              allMatches.isNotEmpty ? allMatches.last.matchday : 1;
          startMatchday = currentOrLastMatchday + 1;
        }
      }

      // Get matches for future matchdays (up to 3 matchdays ahead)
      final endMatchday = startMatchday + 2;

      return allMatches.where((match) {
        return match.status == 'SCHEDULED' &&
            match.matchday >= startMatchday! &&
            match.matchday <= endMatchday;
      }).toList();
    } catch (e) {
      print('Error fetching future matches: $e');
      return [];
    }
  }

  // Get matches for a specific team
  static Future<List<Match>> getMatchesForTeam(
      int teamId, int competitionId) async {
    try {
      final response = await ApiService.getMatchesForCompetition(competitionId);
      final List<dynamic> matchesJson = response['matches'];
      final List<Match> allMatches =
          matchesJson.map((json) => Match.fromJson(json)).toList();

      // Filter for matches involving the specified team
      return allMatches.where((match) {
        return match.homeTeam.id == teamId || match.awayTeam.id == teamId;
      }).toList();
    } catch (e) {
      throw Exception('Failed to load team matches: $e');
    }
  }

  // Get standings for a specific competition
  static Future<StandingsResponse> getStandingsForCompetition(int competitionId) async {
    try {
      final response = await ApiService.getStandingsForCompetition(competitionId);
      return StandingsResponse.fromJson(response);
    } catch (e) {
      throw Exception('Failed to load Serie A standings: $e');
    }
  }
}
