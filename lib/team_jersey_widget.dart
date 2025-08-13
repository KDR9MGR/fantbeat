// team_jersey_widget.dart
import 'package:flutter/material.dart';

class TeamJersey extends StatelessWidget {
  final String teamName;
  final double size;

  const TeamJersey({
    Key? key,
    required this.teamName,
    this.size = 24.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(4),
        color: getTeamColor(teamName),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Text(
          teamName.substring(0, 1),
          style: TextStyle(
            color: getTextColor(teamName),
            fontWeight: FontWeight.bold,
            fontSize: size * 0.5,
          ),
        ),
      ),
    );
  }

  Color getTeamColor(String teamName) {
    // Serie A teams colors
    Map<String, Color> teamColors = {
      'Inter': Color(0xFF0000A0),
      'Milan': Color(0xFFCC0000),
      'Juventus': Color(0xFF000000),
      'Napoli': Color(0xFF0072C6),
      'Roma': Color(0xFF8B0000),
      'Lazio': Color(0xFF99BADD),
      'Atalanta': Color(0xFF1E71B8),
      'Fiorentina': Color(0xFF6C2280),
      'Torino': Color(0xFF7E0023),
      'Cagliari': Color(0xFF000080),
      'Bologna': Color(0xFF991A1D),
      'Verona': Color(0xFFFFEE00),
      'Sassuolo': Color(0xFF008000),
      'Udinese': Color(0xFF000000),
      'Sampdoria': Color(0xFF0047AB),
      'Genoa': Color(0xFFb92021),
      'Empoli': Color(0xFF0078C1),
      'Monza': Color(0xFFFF0000),
      'Como': Color(0xFF0000FF),
      'Parma': Color(0xFFFFD700),
      'Lecce': Color(0xFFFFD700),
      'Venezia': Color(0xFF008000),
      'Frosinone': Color(0xFFFFD700),
      'Salernitana': Color(0xFF9D2235),
    };

    return teamColors[teamName] ?? Colors.grey;
  }

  Color getTextColor(String teamName) {
    // Teams with light jerseys need dark text
    List<String> lightJerseyTeams = [
      'Parma',
      'Lecce',
      'Frosinone',
      'Verona',
    ];

    return lightJerseyTeams.contains(teamName) ? Colors.black : Colors.white;
  }
}
