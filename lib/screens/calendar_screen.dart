import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fantaschedina/team_jersey_widget.dart';

class Matchday {
  final String title;
  final String date;
  final List<MatchDetails> matches;
  final List<UserScore> scores;

  const Matchday({
    required this.title,
    required this.date,
    required this.matches,
    required this.scores,
  });
}

class MatchDetails {
  final String match;
  final String correctPrediction;
  final List<String> predictions;

  const MatchDetails({
    required this.match,
    required this.correctPrediction,
    required this.predictions,
  });
}

class UserScore {
  final String user;
  final int score;

  const UserScore({
    required this.user,
    required this.score,
  });
}

class CalendarScreen extends StatefulWidget {
  @override
  _CalendarScreenState createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  bool showDetails = false;
  bool _isFullScreen = false;
  late Matchday selectedMatchday;

  // Sample data with match details
  final List<Matchday> matchdays = [
    Matchday(
      title: "FOOTBALL MATCHDAY 1",
      date: "2025-01-25",
      matches: [
        MatchDetails(
          match: "Roma - Genoa",
          correctPrediction: "2",
          predictions: ["2", "1X", "1", "2", "1", "X", "2", "1X"],
        ),
        MatchDetails(
          match: "Inter - Milan",
          correctPrediction: "X",
          predictions: ["X", "X", "1", "X", "2", "1", "X", "1X"],
        ),
        MatchDetails(
          match: "Juventus - Napoli",
          correctPrediction: "1",
          predictions: ["1", "1", "1", "X", "2", "X2", "1", "1"],
        ),
        MatchDetails(
          match: "Bologna - Lazio",
          correctPrediction: "1X",
          predictions: ["1X", "1", "1", "1X", "2", "1", "X", "1X"],
        ),
        MatchDetails(
          match: "Atalanta - Fiorentina",
          correctPrediction: "X",
          predictions: ["1", "X", "1", "2", "X", "X", "1", "X"],
        ),
      ],
      scores: [
        UserScore(user: "John Doe", score: 25),
        UserScore(user: "Jane Smith", score: 20),
        UserScore(user: "Alex Johnson", score: 18),
      ],
    ),
    Matchday(
      title: "FOOTBALL MATCHDAY 2",
      date: "2025-02-01",
      matches: [
        MatchDetails(
          match: "Lazio - Roma",
          correctPrediction: "1",
          predictions: ["1", "X", "1", "2", "1", "X", "1", "1"],
        ),
        MatchDetails(
          match: "Milan - Juventus",
          correctPrediction: "2",
          predictions: ["2", "2", "X", "1", "2", "1", "2", "X2"],
        ),
        MatchDetails(
          match: "Napoli - Inter",
          correctPrediction: "X",
          predictions: ["1", "X", "1", "X", "X", "1", "2", "1X"],
        ),
        MatchDetails(
          match: "Genoa - Atalanta",
          correctPrediction: "2",
          predictions: ["2", "1", "2", "2", "1", "X", "2", "2"],
        ),
        MatchDetails(
          match: "Fiorentina - Bologna",
          correctPrediction: "1",
          predictions: ["1", "1", "X", "1", "1", "1", "X", "1"],
        ),
      ],
      scores: [
        UserScore(user: "Jane Smith", score: 22),
        UserScore(user: "John Doe", score: 19),
        UserScore(user: "Alex Johnson", score: 15),
      ],
    ),
    // Add more matchdays...
  ];

  @override
  void initState() {
    super.initState();
    selectedMatchday = matchdays[0];
  }

  @override
  void dispose() {
    if (_isFullScreen) {
      _exitFullScreen();
    }
    super.dispose();
  }

  void _enterFullScreen() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _exitFullScreen() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  void _toggleFullScreen() {
    setState(() {
      _isFullScreen = !_isFullScreen;
      if (_isFullScreen) {
        _enterFullScreen();
      } else {
        _exitFullScreen();
      }
    });
  }

  List<String> _getTeamsFromMatch(String matchText) {
    final parts = matchText.split(' - ');
    return [parts[0], parts[1]];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _isFullScreen
          ? null
          : AppBar(
              flexibleSpace: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2C0B4F), Color(0xFF4A1574)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              title: const Text(
                'Matchday Calendar',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              actions: [
                if (showDetails)
                  IconButton(
                    icon: Icon(Icons.fullscreen),
                    onPressed: _toggleFullScreen,
                    tooltip: 'Enter fullscreen mode',
                  ),
              ],
              elevation: 0,
            ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF1A0B2E),
              const Color(0xFF2C0B4F),
            ],
          ),
        ),
        child: showDetails ? _buildMatchdayDetails() : _buildMatchdaysList(),
      ),
    );
  }

  Widget _buildMatchdaysList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: matchdays.length,
      itemBuilder: (context, index) {
        final matchday = matchdays[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: Colors.white.withOpacity(0.1),
          child: InkWell(
            onTap: () {
              setState(() {
                selectedMatchday = matchday;
                showDetails = true;
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        matchday.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 18,
                        color: Color(0xFFFFD700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Date: ${matchday.date}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events,
                        size: 16,
                        color: Color(0xFFFFD700),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Top scorer: ${matchday.scores.first.user} (${matchday.scores.first.score} pts)',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMatchdayDetails() {
    return Column(
      children: [
        // Header with back button
        if (_isFullScreen)
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              icon: Icon(Icons.fullscreen_exit, color: Colors.white),
              onPressed: _toggleFullScreen,
              tooltip: 'Exit fullscreen mode',
            ),
          ),

        if (!_isFullScreen)
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () {
                    setState(() {
                      showDetails = false;
                    });
                  },
                ),
                Text(
                  selectedMatchday.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

        // Matchday info box
        Container(
          padding: const EdgeInsets.all(16.0),
          margin: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2C0B4F), Color(0xFF4A1574)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                selectedMatchday.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Date: ${selectedMatchday.date}",
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Top Performers:",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              ...selectedMatchday.scores.take(3).map((score) => Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person,
                          size: 16,
                          color: Colors.white70,
                        ),
                        SizedBox(width: 8),
                        Text(
                          "${score.user}: ${score.score} points",
                          style: const TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),

        // Predictions Table
        Expanded(
          child: SingleChildScrollView(
            child: Row(
              children: [
                // Fixed Matches Column
                Container(
                  width: 150,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(8),
                          ),
                        ),
                        child: const Text(
                          "Matches",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      ...selectedMatchday.matches.map((match) {
                        final teams = _getTeamsFromMatch(match.match);
                        final homeTeam = teams[0];
                        final awayTeam = teams[1];

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            border: Border(
                              bottom: BorderSide(color: Colors.white24),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TeamJersey(teamName: homeTeam, size: 20),
                              SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  match.match,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: 4),
                              TeamJersey(teamName: awayTeam, size: 20),
                            ],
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
                        8,
                        (playerIndex) => Column(
                          children: [
                            Container(
                              width: 100,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4A1574),
                                border: Border(
                                  left: BorderSide(color: Colors.white10),
                                ),
                              ),
                              child: Text(
                                "Player ${playerIndex + 1}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            ...selectedMatchday.matches
                                .map((match) => Container(
                                      width: 100,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: match.predictions[playerIndex] ==
                                                match.correctPrediction
                                            ? Colors.green.withOpacity(0.2)
                                            : Colors.white.withOpacity(0.05),
                                        border: Border(
                                          bottom:
                                              BorderSide(color: Colors.white24),
                                          left:
                                              BorderSide(color: Colors.white10),
                                        ),
                                      ),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                            vertical: 4, horizontal: 8),
                                        decoration: BoxDecoration(
                                          color:
                                              match.predictions[playerIndex] ==
                                                      match.correctPrediction
                                                  ? Colors.green
                                                      .withOpacity(0.3)
                                                  : const Color(0xFF2C0B4F)
                                                      .withOpacity(0.3),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: match.predictions[
                                                        playerIndex] ==
                                                    match.correctPrediction
                                                ? Colors.green
                                                : Colors.white24,
                                          ),
                                        ),
                                        child: Text(
                                          match.predictions[playerIndex],
                                          style: TextStyle(
                                            color: match.predictions[
                                                        playerIndex] ==
                                                    match.correctPrediction
                                                ? Colors.green
                                                : Colors.white70,
                                            fontWeight: match.predictions[
                                                        playerIndex] ==
                                                    match.correctPrediction
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
