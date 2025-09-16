import 'dart:async';
import 'package:fantaschedina/screens/LivePredictionsScreen.dart';
import 'package:fantaschedina/screens/standings_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'predictions_screen.dart';
import 'package:fantaschedina/services/auth_service.dart';
import 'package:fantaschedina/services/football_api_provider.dart';
import 'package:fantaschedina/services/serie_a_api_service.dart';
import 'package:fantaschedina/services/user_competition_service.dart';
import 'package:fantaschedina/models/football_data_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController pageController = PageController();
  late Timer _timer;
  bool _isLoading = true;
  String _userName = "User";
  String _matchday = "Matchday";
  String _timeLeft = "Loading...";
  List<Map<String, dynamic>> _leaderboard = [];
  List<Match> _upcomingMatches = [];
  List<Match> _liveMatches = [];

  // Your existing carousel items
  final List<Map<String, String>> carouselItems = [
    {
      "title": "Welcome to FantaSchedina!",
      "subtitle": "Get started with your predictions today.",
      "image": "assets/a2.jpg",
    },
    {
      "title": "Tip of the Day",
      "subtitle": "Always double-check your predictions!",
      "image": "assets/a3.jpg",
    },
    {
      "title": "Weekly Update",
      "subtitle": "New competitions are live now!",
      "image": "assets/a1.jpg",
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadData();

    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (pageController.page == carouselItems.length - 1) {
        pageController.jumpToPage(0);
      } else {
        pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load user data
      final userData = await AuthService.getUserProfile();
      if (userData != null) {
        setState(() {
          _userName = userData['name'] ?? "User";
        });
      }

      // Get Serie A data using the dedicated API service
      
      // Get upcoming Serie A matches
      final upcomingMatches = await SerieAApiService.getUpcomingSerieAMatches();
      setState(() {
        _upcomingMatches = upcomingMatches;

        // Find the current matchday based on the upcoming matches
        if (upcomingMatches.isNotEmpty) {
          _matchday = "Serie A - Matchday ${upcomingMatches[0].matchday ?? 'TBD'}";

          // Calculate time left until the first match
          final firstMatchDate = DateTime.parse(upcomingMatches[0].utcDate);
          final timeLeft = firstMatchDate.difference(DateTime.now());
          if (timeLeft.isNegative) {
            _timeLeft = "Matches started";
          } else if (timeLeft.inDays > 0) {
            _timeLeft = "${timeLeft.inDays} days left";
          } else if (timeLeft.inHours > 0) {
            _timeLeft = "${timeLeft.inHours} hours left";
          } else {
            _timeLeft = "${timeLeft.inMinutes} minutes left";
          }
        } else {
          // Get current matchday from competition data
          SerieAApiService.getCurrentMatchday().then((matchday) {
            setState(() {
              _matchday = "Serie A - Matchday $matchday";
            });
          });
        }
      });

      // Get live Serie A matches
      final liveMatches = await SerieAApiService.getLiveSerieAMatches();
      setState(() {
        _liveMatches = liveMatches;
      });

      // Get leaderboard data from the first user competition
      final userCompetitions =
          await UserCompetitionService.getUserCompetitions();
      if (userCompetitions.isNotEmpty) {
        final standings = await UserCompetitionService.getCompetitionStandings(
            userCompetitions[0].id);

        setState(() {
          _leaderboard = standings
              .map((standing) => {
                    "name": standing.userName,
                    "points": standing.totalPoints,
                    "rank": 0, // We'll calculate this next
                  })
              .toList();

          // Sort by points and add ranks
          _leaderboard.sort((a, b) => b["points"].compareTo(a["points"]));
          for (int i = 0; i < _leaderboard.length; i++) {
            _leaderboard[i]["rank"] = i + 1;
          }

          // Limit to top 3
          if (_leaderboard.length > 3) {
            _leaderboard = _leaderboard.sublist(0, 3);
          }
        });
      } else {
        // Use fallback data if no competitions found
        setState(() {
          _leaderboard = [
            {"name": "John Doe", "points": 120, "rank": 1},
            {"name": "Jane Smith", "points": 110, "rank": 2},
            {"name": "Alex Johnson", "points": 105, "rank": 3},
          ];
        });
      }
    } catch (e) {
      print('Error loading data: $e');
      // Use fallback data for matchday and time left
      setState(() {
        _matchday = "Matchday 12";
        _timeLeft = "12 Hours";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: 55.0, // Added top margin of 40 pixels
                          bottom: 20.0, // Added top margin of 40 pixels
                        ),
                        child: Text(
                          "Welcome $_userName!",
                          style: GoogleFonts.roboto(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: const Color.fromARGB(255, 61, 70, 170),
                          ),
                        ),
                      ),
                    ),
                    // PUT PREDICTIONS Button
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(33, 255, 255, 255),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Text(
                                  _matchday,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color.fromARGB(255, 215, 203, 203),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Time left: $_timeLeft',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) =>
                                              const PredictionsScreen()),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.indigo,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 40, vertical: 20),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text(
                                    'PUT PREDICTIONS',
                                    style: TextStyle(
                                      fontSize: 20,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),

                    // LIVE Section - Moved up
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        "LIVE 🔴",
                        style: GoogleFonts.roboto(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: const Color.fromARGB(255, 61, 70, 170),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => LivePredictionsScreen()),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16.0),
                        margin: const EdgeInsets.symmetric(horizontal: 16.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Weather: Sunny 🌞",
                                      style: const TextStyle(
                                          fontSize: 16, color: Colors.black87),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Day: $_matchday",
                                      style: const TextStyle(
                                          fontSize: 16, color: Colors.black54),
                                    ),
                                  ],
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade700,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) =>
                                              LivePredictionsScreen()),
                                    );
                                  },
                                  child: Text(
                                      "${_liveMatches.isEmpty ? 'NO ' : ''}LIVE",
                                      style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (_liveMatches.isNotEmpty)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "${_liveMatches.length} matches live right now!",
                                    style: const TextStyle(
                                        fontSize: 14, color: Colors.green),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _liveMatches
                                        .map((match) =>
                                            "${match.homeTeam.shortName} vs ${match.awayTeam.shortName}")
                                        .join(", "),
                                    style: const TextStyle(
                                        fontSize: 14, color: Colors.grey),
                                  ),
                                ],
                              )
                            else
                              Text(
                                "No live matches at the moment. Check back later.",
                                style: const TextStyle(
                                    fontSize: 14, color: Colors.grey),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Leaderboard Section
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        "Leaderboard 🏆",
                        style: GoogleFonts.roboto(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: const Color.fromARGB(255, 61, 70, 170),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const StandingsScreen()),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16.0),
                        margin: const EdgeInsets.symmetric(horizontal: 16.0),
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(33, 255, 255, 255),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: _leaderboard.take(3).map((entry) {
                            int index = _leaderboard.indexOf(entry);
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 8.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.yellow.shade700,
                                    child: Text(
                                      entry["rank"].toString(),
                                      style: const TextStyle(
                                        color:
                                            Color.fromARGB(255, 119, 118, 118),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      entry["name"],
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color:
                                            Color.fromARGB(221, 219, 215, 215),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    "Points: ${entry["points"]}",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.emoji_events,
                                    color: index == 0
                                        ? Colors.yellow.shade700
                                        : (index == 1
                                            ? Colors.grey.shade500
                                            : Colors.brown.shade400),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Carousel Section
                    Container(
                      height: 200,
                      child: PageView.builder(
                        controller: pageController,
                        itemCount: carouselItems.length,
                        itemBuilder: (context, index) {
                          final item = carouselItems[index];
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8.0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              image: DecorationImage(
                                image: AssetImage(item["image"]!),
                                fit: BoxFit.cover,
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: LinearGradient(
                                  colors: [Colors.black54, Colors.transparent],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item["title"]!,
                                      style: GoogleFonts.lato(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item["subtitle"]!,
                                      style: GoogleFonts.lato(
                                        color: Colors.white70,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }
}
