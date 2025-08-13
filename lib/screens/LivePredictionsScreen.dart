import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fantaschedina/services/football_api_provider.dart';
import 'package:fantaschedina/services/auth_service.dart';
import 'package:fantaschedina/services/user_competition_service.dart';
import 'package:fantaschedina/models/football_data_models.dart';
import 'package:intl/intl.dart';

class LivePredictionsScreen extends StatefulWidget {
  @override
  _LivePredictionsScreenState createState() => _LivePredictionsScreenState();
}

class _LivePredictionsScreenState extends State<LivePredictionsScreen> {
  bool _isLoading = true;
  String _matchday = "Matchday";
  String _currentDate = "";
  List<Match> _liveMatches = [];
  List<Map<String, dynamic>> _playerPredictions = [];

  // Timer to refresh live data
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadData();

    // Set up a timer to refresh live data every 60 seconds
    _refreshTimer = Timer.periodic(Duration(seconds: 60), (timer) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Set current date
      _currentDate = DateFormat('dd MMMM yyyy').format(DateTime.now());

      // Get competitions - using Serie A for example (ID: 2019)
      final competitionId = 2019; // Serie A

      // Get live matches
      final liveMatches =
          await FootballApiProvider.getLiveMatches(competitionId);

      // If no live matches, get upcoming matches instead
      final matches = liveMatches.isEmpty
          ? await FootballApiProvider.getUpcomingMatches(competitionId)
          : liveMatches;

      if (matches.isNotEmpty) {
        setState(() {
          _liveMatches = matches;
          _matchday = "Matchday ${matches[0].matchday}";
        });

        // Get user competitions to fetch user predictions
        final userCompetitions =
            await UserCompetitionService.getUserCompetitions();

        if (userCompetitions.isNotEmpty) {
          // Generate mock player prediction data
          // In a real app, this would come from your backend
          List<Map<String, dynamic>> playerPredictions = [];

          // Mock 8 players with random predictions for each match
          for (int i = 0; i < 8; i++) {
            final playerName = i == 0 ? "You" : "Player ${i + 1}";
            final predictions = matches.map((match) {
              // For demonstration, generate different prediction types (1, X, 2, 1X, X2)
              final predictionOptions = ["1", "X", "2", "1X", "X2"];
              final predictionIndex = (match.id + i) % predictionOptions.length;
              final prediction = predictionOptions[predictionIndex];

              // For actual score, randomly decide if the prediction was correct
              final correctPrediction = (match.id + i) % 3 == 0;

              return {
                "matchId": match.id,
                "prediction": prediction,
                "isCorrect": correctPrediction,
                "correctPrediction":
                    predictionOptions[(match.id) % predictionOptions.length]
              };
            }).toList();

            playerPredictions.add({
              "name": playerName,
              "predictions": predictions,
            });
          }

          setState(() {
            _playerPredictions = playerPredictions;
          });
        }
      } else {
        // No matches found - show dummy data
        setState(() {
          _matchday = "No Live Matches";
        });
      }
    } catch (e) {
      print('Error loading live matches: $e');
      // Use fallback data
      setState(() {
        _matchday = "Matchday 23";
        _currentDate = "14 February 2025";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(
          "LIVE PREDICTIONS",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 61, 70, 170),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // LIVE Status Box
                Container(
                  padding: const EdgeInsets.all(16.0),
                  margin: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _liveMatches.any((match) =>
                                      match.status == 'IN_PLAY' ||
                                      match.status == 'PAUSED')
                                  ? Colors.red
                                  : Colors.orange,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  _liveMatches.any((match) =>
                                          match.status == 'IN_PLAY' ||
                                          match.status == 'PAUSED')
                                      ? "LIVE"
                                      : "UPCOMING",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        _matchday,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        _currentDate,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),

                // Predictions Table
                Expanded(
                  child: _liveMatches.isEmpty
                      ? Center(
                          child: Text(
                            "No live or upcoming matches at the moment.",
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : _buildPredictionsTable(),
                ),
              ],
            ),
    );
  }

  Widget _buildPredictionsTable() {
    return SingleChildScrollView(
      child: Row(
        children: [
          // Fixed Matches Column
          Container(
            width: 150, // Fixed width for match names
            child: Column(
              children: [
                // Header
                Container(
                  padding: EdgeInsets.all(12),
                  color: Colors.white12,
                  child: Text(
                    "Matches",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Match Names
                ..._liveMatches.map((match) {
                  // Find any player prediction for this match
                  Map<String, dynamic>? anyPrediction =
                      _playerPredictions.isNotEmpty &&
                              _playerPredictions[0]["predictions"].isNotEmpty
                          ? _playerPredictions[0]["predictions"].firstWhere(
                              (pred) => pred["matchId"] == match.id,
                              orElse: () => null)
                          : null;

                  final matchName =
                      "${match.homeTeam.shortName} - ${match.awayTeam.shortName}";

                  return Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: anyPrediction != null && anyPrediction["isCorrect"]
                          ? Colors.green.withOpacity(0.2)
                          : Colors.transparent,
                      border: Border(
                        bottom: BorderSide(color: Colors.white24),
                      ),
                    ),
                    child: Text(
                      matchName,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }).toList(),
              ],
            ),
          ),

          // Scrollable Predictions
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(
                  _playerPredictions.length,
                  (playerIndex) => Column(
                    children: [
                      // Header
                      Container(
                        width: 100, // Fixed width for predictions
                        padding: EdgeInsets.all(12),
                        color: Colors.white12,
                        child: Text(
                          _playerPredictions[playerIndex]["name"],
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      // Predictions
                      ..._liveMatches.map((match) {
                        // Find prediction for this match
                        Map<String, dynamic>? prediction =
                            _playerPredictions[playerIndex]["predictions"]
                                .firstWhere(
                                    (pred) => pred["matchId"] == match.id,
                                    orElse: () => null);

                        final isCorrect =
                            prediction != null && prediction["isCorrect"];
                        final predText =
                            prediction != null ? prediction["prediction"] : "?";

                        return Container(
                          width: 100, // Fixed width for predictions
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isCorrect
                                ? Colors.green.withOpacity(0.2)
                                : Colors.transparent,
                            border: Border(
                              bottom: BorderSide(color: Colors.white24),
                            ),
                          ),
                          child: Text(
                            predText,
                            style: TextStyle(
                              color: isCorrect ? Colors.green : Colors.white70,
                              fontWeight: isCorrect
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
