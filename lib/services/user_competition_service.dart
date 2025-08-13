import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:fantaschedina/models/football_data_models.dart';
import 'package:fantaschedina/services/auth_service.dart';

// This service will handle user-created competitions/leagues
// Since we don't have a backend, we'll store this data in SharedPreferences for now
class UserCompetitionService {
  static const String _competitionsKey = 'user_competitions';
  static const String _predictionsKey = 'user_predictions';
  static final Uuid _uuid = Uuid();

  // Get all user competitions
  static Future<List<UserCompetition>> getAllCompetitions() async {
    final prefs = await SharedPreferences.getInstance();
    final String? competitionsJson = prefs.getString(_competitionsKey);

    if (competitionsJson == null) {
      return [];
    }

    final List<dynamic> competitionsList = jsonDecode(competitionsJson);
    return competitionsList
        .map((json) => UserCompetition.fromJson(json))
        .toList();
  }

  // Get competitions user is a member of
  static Future<List<UserCompetition>> getUserCompetitions() async {
    final userId = await _getUserId();
    if (userId == null) {
      return [];
    }

    final allCompetitions = await getAllCompetitions();
    return allCompetitions
        .where((comp) => comp.members.contains(userId))
        .toList();
  }

  // Get competitions created by the user
  static Future<List<UserCompetition>> getCreatedCompetitions() async {
    final userId = await _getUserId();
    if (userId == null) {
      return [];
    }

    final allCompetitions = await getAllCompetitions();
    return allCompetitions.where((comp) => comp.creatorId == userId).toList();
  }

  // Get competition by ID
  static Future<UserCompetition?> getCompetitionById(String id) async {
    final allCompetitions = await getAllCompetitions();
    final competitionList =
        allCompetitions.where((comp) => comp.id == id).toList();
    return competitionList.isNotEmpty ? competitionList.first : null;
  }

  // Create a new competition
  static Future<UserCompetition> createCompetition({
    required String name,
    required String description,
    required List<int> includedCompetitionIds,
  }) async {
    final userId = await _getUserId();
    if (userId == null) {
      throw Exception('User not logged in');
    }

    final newCompetition = UserCompetition(
      id: _uuid.v4(),
      name: name,
      description: description,
      creatorId: userId,
      inviteCode: _generateInviteCode(),
      createdAt: DateTime.now(),
      members: [userId],
      includedCompetitionIds: includedCompetitionIds,
    );

    final allCompetitions = await getAllCompetitions();
    allCompetitions.add(newCompetition);

    await _saveCompetitions(allCompetitions);
    return newCompetition;
  }

  // Join a competition with invite code
  static Future<UserCompetition> joinCompetition(String inviteCode) async {
    final userId = await _getUserId();
    if (userId == null) {
      throw Exception('User not logged in');
    }

    final allCompetitions = await getAllCompetitions();
    final competitionList =
        allCompetitions.where((comp) => comp.inviteCode == inviteCode).toList();

    if (competitionList.isEmpty) {
      throw Exception('Invalid invite code');
    }

    final competition = competitionList.first;
    if (competition.members.contains(userId)) {
      throw Exception('Already a member of this competition');
    }

    // Clone and update the competition with the new member
    final updatedMembers = List<String>.from(competition.members)..add(userId);
    final updatedCompetition = UserCompetition(
      id: competition.id,
      name: competition.name,
      description: competition.description,
      creatorId: competition.creatorId,
      inviteCode: competition.inviteCode,
      createdAt: competition.createdAt,
      members: updatedMembers,
      includedCompetitionIds: competition.includedCompetitionIds,
    );

    // Replace the old competition with the updated one
    final updatedCompetitions = allCompetitions
        .map((comp) => comp.id == competition.id ? updatedCompetition : comp)
        .toList();

    await _saveCompetitions(updatedCompetitions);
    return updatedCompetition;
  }

  // Leave a competition
  static Future<void> leaveCompetition(String competitionId) async {
    final userId = await _getUserId();
    if (userId == null) {
      throw Exception('User not logged in');
    }

    final allCompetitions = await getAllCompetitions();
    final competitionList =
        allCompetitions.where((comp) => comp.id == competitionId).toList();

    if (competitionList.isEmpty) {
      throw Exception('Competition not found');
    }

    final competition = competitionList.first;
    if (!competition.members.contains(userId)) {
      throw Exception('Not a member of this competition');
    }

    // If user is the creator, don't allow them to leave
    if (competition.creatorId == userId) {
      throw Exception(
          'Competition creator cannot leave. Delete the competition instead.');
    }

    // Clone and update the competition without the member
    final updatedMembers = List<String>.from(competition.members)
      ..remove(userId);
    final updatedCompetition = UserCompetition(
      id: competition.id,
      name: competition.name,
      description: competition.description,
      creatorId: competition.creatorId,
      inviteCode: competition.inviteCode,
      createdAt: competition.createdAt,
      members: updatedMembers,
      includedCompetitionIds: competition.includedCompetitionIds,
    );

    // Replace the old competition with the updated one
    final updatedCompetitions = allCompetitions
        .map((comp) => comp.id == competition.id ? updatedCompetition : comp)
        .toList();

    await _saveCompetitions(updatedCompetitions);
  }

  // Delete a competition (creator only)
  static Future<void> deleteCompetition(String competitionId) async {
    final userId = await _getUserId();
    if (userId == null) {
      throw Exception('User not logged in');
    }

    final allCompetitions = await getAllCompetitions();
    final competitionList =
        allCompetitions.where((comp) => comp.id == competitionId).toList();

    if (competitionList.isEmpty) {
      throw Exception('Competition not found');
    }

    final competition = competitionList.first;
    if (competition.creatorId != userId) {
      throw Exception('Only the creator can delete a competition');
    }

    // Remove the competition
    final updatedCompetitions =
        allCompetitions.where((comp) => comp.id != competitionId).toList();

    await _saveCompetitions(updatedCompetitions);

    // Also delete all predictions for this competition
    // This would be handled by database cascades in a real app
    await _deleteCompetitionPredictions(competitionId);
  }

  // Save user prediction for a match
  static Future<UserPrediction> savePrediction({
    required String competitionId,
    required int matchId,
    required int homeScore,
    required int awayScore,
  }) async {
    final userId = await _getUserId();
    if (userId == null) {
      throw Exception('User not logged in');
    }

    // Check if competition exists and user is a member
    final competition = await getCompetitionById(competitionId);
    if (competition == null) {
      throw Exception('Competition not found');
    }

    if (!competition.members.contains(userId)) {
      throw Exception('Not a member of this competition');
    }

    // Get existing predictions
    final allPredictions = await _getAllPredictions();

    // Check if prediction already exists
    final existingPrediction = allPredictions.firstWhere(
      (pred) => pred.userId == userId && pred.matchId == matchId,
      orElse: () => UserPrediction(
        id: '',
        userId: '',
        matchId: 0,
        homeScore: 0,
        awayScore: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    UserPrediction prediction;

    if (existingPrediction.id.isEmpty) {
      // Create new prediction
      prediction = UserPrediction(
        id: _uuid.v4(),
        userId: userId,
        matchId: matchId,
        homeScore: homeScore,
        awayScore: awayScore,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      allPredictions.add(prediction);
    } else {
      // Update existing prediction
      prediction = UserPrediction(
        id: existingPrediction.id,
        userId: userId,
        matchId: matchId,
        homeScore: homeScore,
        awayScore: awayScore,
        createdAt: existingPrediction.createdAt,
        updatedAt: DateTime.now(),
        points: existingPrediction.points,
      );

      // Replace the old prediction
      final index =
          allPredictions.indexWhere((pred) => pred.id == existingPrediction.id);
      allPredictions[index] = prediction;
    }

    // Save the updated predictions
    await _savePredictions(allPredictions);
    return prediction;
  }

  // Get user predictions for a competition
  static Future<List<UserPrediction>> getUserPredictions(
      String competitionId) async {
    final userId = await _getUserId();
    if (userId == null) {
      return [];
    }

    // Get all predictions
    final allPredictions = await _getAllPredictions();

    // Filter predictions for this user
    return allPredictions.where((pred) => pred.userId == userId).toList();
  }

  // Get user prediction for a specific match
  static Future<UserPrediction?> getUserPredictionForMatch(int matchId) async {
    final userId = await _getUserId();
    if (userId == null) {
      return null;
    }

    final allPredictions = await _getAllPredictions();
    final matchingPredictions = allPredictions
        .where((pred) => pred.userId == userId && pred.matchId == matchId)
        .toList();

    return matchingPredictions.isNotEmpty ? matchingPredictions.first : null;
  }

  // Get standings for a competition
  static Future<List<UserStanding>> getCompetitionStandings(
      String competitionId) async {
    // In a real app, this would be calculated on the server
    // Here, we'll do a simple calculation

    final competition = await getCompetitionById(competitionId);
    if (competition == null) {
      return [];
    }

    final allPredictions = await _getAllPredictions();

    // Group predictions by user
    final Map<String, List<UserPrediction>> userPredictions = {};

    for (final userId in competition.members) {
      userPredictions[userId] =
          allPredictions.where((pred) => pred.userId == userId).toList();
    }

    // Calculate standings
    final List<UserStanding> standings = [];

    for (final userId in userPredictions.keys) {
      final predictions = userPredictions[userId] ?? [];

      // In a real app, we would calculate points based on actual match results
      // For now, we'll use mock data
      int totalPoints = 0;
      int correctResults = 0;
      int correctScores = 0;

      for (final prediction in predictions) {
        if (prediction.points != null) {
          totalPoints += prediction.points!;

          // Simple logic: if points > 1, it's a correct score, else if points > 0, it's a correct result
          if (prediction.points! > 1) {
            correctScores++;
            correctResults++;
          } else if (prediction.points! > 0) {
            correctResults++;
          }
        }
      }

      // Get user name from profile
      final userData = await AuthService.getUserProfile();
      final userName = userData != null && userData['id'] == userId
          ? userData['name']
          : 'User ${userId.substring(0, 4)}';

      standings.add(UserStanding(
        userId: userId,
        userName: userName,
        totalPoints: totalPoints,
        correctResults: correctResults,
        correctScores: correctScores,
      ));
    }

    // Sort by points (descending)
    standings.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));

    return standings;
  }

  // Helper methods

  static Future<String?> _getUserId() async {
    final userData = await AuthService.getUserProfile();
    return userData != null ? userData['id'] : null;
  }

  static String _generateInviteCode() {
    // Generate a simple 6-character alphanumeric code
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Uuid().v4();
    String code = '';

    for (int i = 0; i < 6; i++) {
      final index = random.codeUnitAt(i % random.length) % chars.length;
      code += chars[index];
    }

    return code;
  }

  static Future<void> _saveCompetitions(
      List<UserCompetition> competitions) async {
    final prefs = await SharedPreferences.getInstance();
    final competitionsJson =
        jsonEncode(competitions.map((comp) => comp.toJson()).toList());
    await prefs.setString(_competitionsKey, competitionsJson);
  }

  static Future<List<UserPrediction>> _getAllPredictions() async {
    final prefs = await SharedPreferences.getInstance();
    final String? predictionsJson = prefs.getString(_predictionsKey);

    if (predictionsJson == null) {
      return [];
    }

    final List<dynamic> predictionsList = jsonDecode(predictionsJson);
    return predictionsList
        .map((json) => UserPrediction.fromJson(json))
        .toList();
  }

  static Future<void> _savePredictions(List<UserPrediction> predictions) async {
    final prefs = await SharedPreferences.getInstance();
    final predictionsJson =
        jsonEncode(predictions.map((pred) => pred.toJson()).toList());
    await prefs.setString(_predictionsKey, predictionsJson);
  }

  static Future<void> _deleteCompetitionPredictions(
      String competitionId) async {
    // In a real app with a backend, this would be handled by the server
    // Here, we'll just keep all predictions (no direct link between predictions and competitions)
  }
}
