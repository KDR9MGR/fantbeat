import 'package:flutter/material.dart';
import 'package:fantaschedina/services/user_competition_service.dart';
import 'package:fantaschedina/services/auth_service.dart';
import 'package:fantaschedina/models/football_data_models.dart';
import 'package:fantaschedina/services/football_api_provider.dart';

class StandingsScreen extends StatefulWidget {
  const StandingsScreen({super.key});

  @override
  _StandingsScreenState createState() => _StandingsScreenState();
}

class _StandingsScreenState extends State<StandingsScreen> {
  bool _isLoading = true;
  List<UserCompetition> _competitions = [];
  String _selectedCompetitionId = "";
  List<UserStanding> _standings = [];
  List<TableEntry> _footballStandings = [];
  bool _isFootballLeague = false;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get user ID
      final userData = await AuthService.getUserProfile();
      _currentUserId = userData?['id'];

      // Get user competitions
      final competitions = await UserCompetitionService.getUserCompetitions();

      // Add Serie A as a special option
      final serieACompetition = UserCompetition(
        id: "serie-a",
        name: "Serie A Standings",
        description: "Official Serie A league standings",
        creatorId: "system",
        inviteCode: "SERIEA",
        createdAt: DateTime.now(),
        members: [],
        includedCompetitionIds: [2019],
      );

      final allCompetitions = [serieACompetition, ...competitions];

      if (allCompetitions.isNotEmpty) {
        setState(() {
          _competitions = allCompetitions;
          _selectedCompetitionId = allCompetitions[0].id;
        });

        // Load standings for the first competition (Serie A)
        await _loadStandings(allCompetitions[0].id);
      } else {
        // Create default competition and standings if no competitions found
    final defaultCompetitions = [
          UserCompetition(
            id: "league-a",
            name: "League A",
            description: "League A",
            creatorId: _currentUserId ?? "user1",
            inviteCode: "AAABBB",
            createdAt: DateTime.now(),
            members: [_currentUserId ?? "user1"],
            includedCompetitionIds: [2019],
          ),
          UserCompetition(
            id: "league-b",
            name: "League B",
            description: "League B",
            creatorId: _currentUserId ?? "user1",
            inviteCode: "XXXYYY",
            createdAt: DateTime.now(),
            members: [_currentUserId ?? "user1"],
            includedCompetitionIds: [2021],
          ),
        ];

        setState(() {
          _competitions = defaultCompetitions;
    _selectedCompetitionId = defaultCompetitions[0].id;
        });

        // Create default standings
    _createDefaultStandings(_selectedCompetitionId);
      }
    } catch (e) {
      print('Error loading competitions: $e');
      _createDefaultStandings("default-league");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadStandings(String competitionId) async {
    try {
      // Check if this is Serie A (football league) or user competition
      if (competitionId == "serie-a" || competitionId.contains("2019")) {
        // Load football league standings for Serie A
        await _loadFootballStandings(2019); // Serie A competition ID
      } else {
        // Load user competition standings
        final standings =
            await UserCompetitionService.getCompetitionStandings(competitionId);

        setState(() {
          _standings = standings;
          _isFootballLeague = false;
        });
      }
    } catch (e) {
      print('Error loading standings: $e');
      _createDefaultStandings(competitionId);
    }
  }

  Future<void> _loadFootballStandings(int competitionId) async {
    try {
      final standingsResponse = await FootballApiProvider.getStandingsForCompetition(competitionId);
      
      if (standingsResponse.standings.isNotEmpty) {
        setState(() {
          _footballStandings = standingsResponse.standings.first.table;
          _isFootballLeague = true;
        });
      } else {
        throw Exception('No standings data available');
      }
    } catch (e) {
      print('Error loading football standings: $e');
      // Show error message to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load Serie A standings: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      _createDefaultStandings("serie-a");
    }
  }

  void _createDefaultStandings(String competitionId) {
    // Create default standings data
    final bool isLeagueA = competitionId == "league-a" || _competitions.isEmpty;

    final defaultStandings = isLeagueA
        ? [
            UserStanding(
              userId: _currentUserId ?? "user1",
              userName: "John Doe",
              totalPoints: 150,
              correctResults: 25,
              correctScores: 15,
            ),
            UserStanding(
              userId: "user2",
              userName: "Jane Smith",
              totalPoints: 140,
              correctResults: 23,
              correctScores: 14,
            ),
            UserStanding(
              userId: "user3",
              userName: "Alex Johnson",
              totalPoints: 135,
              correctResults: 22,
              correctScores: 13,
            ),
            UserStanding(
              userId: "user4",
              userName: "Chris Brown",
              totalPoints: 130,
              correctResults: 21,
              correctScores: 12,
            ),
          ]
        : [
            UserStanding(
              userId: "user5",
              userName: "Emily Clark",
              totalPoints: 200,
              correctResults: 35,
              correctScores: 20,
            ),
            UserStanding(
              userId: "user6",
              userName: "Michael Green",
              totalPoints: 195,
              correctResults: 33,
              correctScores: 19,
            ),
            UserStanding(
              userId: _currentUserId ?? "user1",
              userName: "John Doe",
              totalPoints: 190,
              correctResults: 32,
              correctScores: 18,
            ),
            UserStanding(
              userId: "user7",
              userName: "Ryan Wilson",
              totalPoints: 185,
              correctResults: 31,
              correctScores: 17,
            ),
          ];

    setState(() {
      _standings = defaultStandings;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Text("Championship Standings"),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              if (_selectedCompetitionId.isNotEmpty) {
                _loadStandings(_selectedCompetitionId);
              } else {
                _loadData();
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Standings refreshed")),
              );
            },
          )
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Dropdown to switch between competitions
                  DropdownButton<String>(
                    value: _selectedCompetitionId,
                    isExpanded: true,
                    items: _competitions.map((comp) {
                      return DropdownMenuItem<String>(
                        value: comp.id,
                        child: Text(
                          comp.name,
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade800),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null && value != _selectedCompetitionId) {
                        setState(() {
                          _selectedCompetitionId = value;
                        });
                        _loadStandings(value);
                      }
                    },
                  ),
                  SizedBox(height: 16),
                  // Standings table
                  Expanded(
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Rankings",
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Divider(),
                            Expanded(
                              child: _isFootballLeague 
                                ? _buildFootballStandings()
                                : _buildUserStandings(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildFootballStandings() {
    return ListView.builder(
      itemCount: _footballStandings.length,
      itemBuilder: (context, index) {
        final entry = _footballStandings[index];
        
        return Card(
          elevation: 2,
          margin: EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            leading: CircleAvatar(
              backgroundColor: _getPositionColor(entry.position),
              child: Text(
                "${entry.position}",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              entry.team.name,
              style: TextStyle(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              "P: ${entry.playedGames} | W: ${entry.won} | D: ${entry.draw} | L: ${entry.lost}",
              style: TextStyle(fontSize: 12),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "${entry.points}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.blue.shade900,
                  ),
                ),
                Text(
                  "GD: ${entry.goalDifference > 0 ? '+' : ''}${entry.goalDifference}",
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUserStandings() {
    return ListView.builder(
      itemCount: _standings.length,
      itemBuilder: (context, index) {
        final standing = _standings[index];
        final bool isLoggedInUser = standing.userId == _currentUserId;

        return Card(
          color: isLoggedInUser ? Colors.blue.shade100 : Colors.white,
          elevation: 2,
          margin: EdgeInsets.symmetric(vertical: 8),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 8),
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade700,
              child: Text(
                "${index + 1}",
                style: TextStyle(color: Colors.white),
              ),
            ),
            title: Text(
              standing.userName,
              style: TextStyle(
                fontWeight: isLoggedInUser ? FontWeight.bold : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              "Correct: ${standing.correctResults} (${standing.correctScores} perfect)",
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              "Points: ${standing.totalPoints}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.blue.shade900,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  Color _getPositionColor(int position) {
    if (position <= 4) {
      return Colors.green; // Champions League
    } else if (position <= 6) {
      return Colors.orange; // Europa League
    } else if (position >= 18) {
      return Colors.red; // Relegation
    } else {
      return Colors.blue.shade700; // Mid-table
    }
  }
}
