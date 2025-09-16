import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:fantaschedina/team_jersey_widget.dart';
import 'package:fantaschedina/services/football_api_provider.dart';
import 'package:fantaschedina/services/serie_a_api_service.dart';
import 'package:fantaschedina/services/user_competition_service.dart';
import 'package:fantaschedina/models/football_data_models.dart';
import 'package:fantaschedina/services/auth_service.dart';
import 'package:intl/intl.dart';

class PredictionsScreen extends StatefulWidget {
  const PredictionsScreen({super.key});

  @override
  _PredictionsScreenState createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends State<PredictionsScreen>
    with TickerProviderStateMixin {
  // State variables
  bool _isLoading = true;
  bool _isFutureLoading = false;
  int doubleChancesUsed = 0;
  static const int maxDoubleChances = 2;
  Timer? _timer;
  Duration? _timeUntilCutoff;
  Map<String, List<Map<String, dynamic>>> matchesByDate = {};
  List<String> sortedDates = [];
  Map<String, List<Map<String, dynamic>>> futureMatchesByDate = {};
  List<String> sortedFutureDates = [];
  int currentMatchday = 0;
  String? userId;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Get user ID
      final userData = await AuthService.getUserProfile();
      userId = userData?['id'];

      // Get Serie A competition (ID: 2019)
      final competitionId = 2019;

      // Get all match types
      final upcomingMatches =
          await FootballApiProvider.getUpcomingMatches(competitionId);
      final liveMatches =
          await FootballApiProvider.getLiveMatches(competitionId);
      final finishedMatches =
          await FootballApiProvider.getFinishedMatches(competitionId);
      final allMatches = [
        ...finishedMatches,
        ...liveMatches,
        ...upcomingMatches
      ];

      if (allMatches.isNotEmpty) {
        // Get current matchday and group matches by date
        currentMatchday = allMatches[0].matchday;
        final Map<String, List<Map<String, dynamic>>> groupedMatches = {};

        for (var match in allMatches) {
          final matchDateTime = DateTime.parse(match.utcDate);
          final dateStr =
              DateFormat('EEEE d MMMM', 'it_IT').format(matchDateTime);

          // Check existing prediction
          final existingPrediction =
              await UserCompetitionService.getUserPredictionForMatch(match.id);
          String? selectedPrediction;

          if (existingPrediction != null) {
            // Convert score to 1X2 format
            selectedPrediction = existingPrediction.homeScore >
                    existingPrediction.awayScore
                ? '1'
                : existingPrediction.homeScore < existingPrediction.awayScore
                    ? '2'
                    : 'X';

            // Count double chances
            if (['1X', '12', 'X2'].contains(selectedPrediction)) {
              doubleChancesUsed++;
            }
          }

          // Determine match status and score display
          final timeStr = DateFormat('HH:mm').format(matchDateTime);
          String status = "upcoming";
          String scoreDisplay = timeStr;

          if (match.status == 'FINISHED') {
            status = "finished";
            scoreDisplay =
                "${match.score.fullTime?.home ?? 0} - ${match.score.fullTime?.away ?? 0}";
          } else if (match.status == 'IN_PLAY' || match.status == 'PAUSED') {
            status = "live";
            scoreDisplay =
                "${match.score.fullTime?.home ?? 0} - ${match.score.fullTime?.away ?? 0}";
          }

          final matchData = {
            'id': match.id.toString(),
            'homeTeam': match.homeTeam.shortName,
            'homeTeamId': match.homeTeam.id,
            'awayTeam': match.awayTeam.shortName,
            'awayTeamId': match.awayTeam.id,
            'date': dateStr,
            'time': timeStr,
            'scoreDisplay': scoreDisplay,
            'status': status,
            'selectedPrediction': selectedPrediction,
            'predictionOptions': ['1', 'X', '2', '1X', '12', 'X2'],
            'isEnabled': doubleChancesUsed < maxDoubleChances ||
                selectedPrediction != null,
            'matchObject': match,
            'matchday': match.matchday,
          };

          groupedMatches.putIfAbsent(dateStr, () => []).add(matchData);
        }

        // Sort dates
        final dates = groupedMatches.keys.toList();
        dates.sort((a, b) {
          return DateFormat('EEEE d MMMM', 'it_IT')
              .parse(a)
              .compareTo(DateFormat('EEEE d MMMM', 'it_IT').parse(b));
        });

        setState(() {
          matchesByDate = groupedMatches;
          sortedDates = dates;
        });

        // Setup timer for the earliest upcoming match
        _setupTimer(upcomingMatches);

        // Load future matches after current matchday
        _loadFutureMatches(competitionId);
      }
    } catch (e) {
      print('Error loading matches: $e');
      _loadFallbackData();
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadFutureMatches(int competitionId) async {
    setState(() => _isFutureLoading = true);

    try {
      // Get future matches for next 3 matchdays
      final futureMatches = await FootballApiProvider.getFutureMatches(
          competitionId,
          startMatchday: currentMatchday + 1);

      if (futureMatches.isEmpty) {
        setState(() => _isFutureLoading = false);
        _loadFallbackFutureData();
        return;
      }

      final Map<String, List<Map<String, dynamic>>> groupedFutureMatches = {};

      // Group future matches by date
      for (var match in futureMatches) {
        final matchDateTime = DateTime.parse(match.utcDate);
        final dateStr =
            DateFormat('EEEE d MMMM', 'it_IT').format(matchDateTime);
        final timeStr = DateFormat('HH:mm').format(matchDateTime);

        final matchData = {
          'id': match.id.toString(),
          'homeTeam': match.homeTeam.shortName,
          'homeTeamId': match.homeTeam.id,
          'awayTeam': match.awayTeam.shortName,
          'awayTeamId': match.awayTeam.id,
          'date': dateStr,
          'time': timeStr,
          'scoreDisplay': timeStr,
          'status': "future",
          'matchday': match.matchday,
          'matchdayInfo': 'Giornata ${match.matchday}',
        };

        groupedFutureMatches.putIfAbsent(dateStr, () => []).add(matchData);
      }

      // Sort future dates
      final futureDates = groupedFutureMatches.keys.toList();
      futureDates.sort((a, b) {
        return DateFormat('EEEE d MMMM', 'it_IT')
            .parse(a)
            .compareTo(DateFormat('EEEE d MMMM', 'it_IT').parse(b));
      });

      setState(() {
        futureMatchesByDate = groupedFutureMatches;
        sortedFutureDates = futureDates;
        _isFutureLoading = false;
      });
    } catch (e) {
      print('Error loading future matches: $e');
      _loadFallbackFutureData();
      setState(() => _isFutureLoading = false);
    }
  }

  void _loadFallbackData() {
    final today = DateTime.now();
    final tomorrow = today.add(Duration(days: 1));
    final todayStr = DateFormat('EEEE d MMMM', 'it_IT').format(today);
    final tomorrowStr = DateFormat('EEEE d MMMM', 'it_IT').format(tomorrow);

    // Create match data
    matchesByDate = {
      todayStr: [
        _createFallbackMatch('1', 'Roma', 100, 'Genoa', 107, todayStr, '20:45'),
        _createFallbackMatch(
            '2', 'Bologna', 103, 'Monza', 108, todayStr, '18:30'),
      ],
      tomorrowStr: [
        _createFallbackMatch(
            '3', 'Inter', 108, 'Milan', 98, tomorrowStr, '20:45'),
        _createFallbackMatch(
            '4', 'Juventus', 109, 'Napoli', 113, tomorrowStr, '18:30'),
      ],
    };

    sortedDates = [todayStr, tomorrowStr];
    currentMatchday = 33;

    // Load fallback future data
    _loadFallbackFutureData();
  }

  void _loadFallbackFutureData() {
    final today = DateTime.now();
    final nextWeek = today.add(Duration(days: 7));
    final nextWeekStr = DateFormat('EEEE d MMMM', 'it_IT').format(nextWeek);
    final twoWeeksLater = today.add(Duration(days: 14));
    final twoWeeksLaterStr =
        DateFormat('EEEE d MMMM', 'it_IT').format(twoWeeksLater);

    // Create future match data
    futureMatchesByDate = {
      nextWeekStr: [
        _createFutureFallbackMatch('101', 'Roma', 100, 'Lazio', 110,
            nextWeekStr, '20:45', currentMatchday + 1),
        _createFutureFallbackMatch('102', 'Atalanta', 102, 'Torino', 112,
            nextWeekStr, '18:30', currentMatchday + 1),
      ],
      twoWeeksLaterStr: [
        _createFutureFallbackMatch('103', 'Milan', 98, 'Venezia', 115,
            twoWeeksLaterStr, '20:45', currentMatchday + 2),
        _createFutureFallbackMatch('104', 'Napoli', 113, 'Fiorentina', 99,
            twoWeeksLaterStr, '18:30', currentMatchday + 2),
      ],
    };

    sortedFutureDates = [nextWeekStr, twoWeeksLaterStr];
  }

  Map<String, dynamic> _createFallbackMatch(
      String id,
      String homeTeam,
      int homeTeamId,
      String awayTeam,
      int awayTeamId,
      String date,
      String time) {
    return {
      'id': id,
      'homeTeam': homeTeam,
      'homeTeamId': homeTeamId,
      'awayTeam': awayTeam,
      'awayTeamId': awayTeamId,
      'date': date,
      'time': time,
      'scoreDisplay': time,
      'status': 'upcoming',
      'selectedPrediction': null,
      'predictionOptions': ['1', 'X', '2', '1X', '12', 'X2'],
      'isEnabled': true,
      'matchday': currentMatchday,
    };
  }

  Map<String, dynamic> _createFutureFallbackMatch(
      String id,
      String homeTeam,
      int homeTeamId,
      String awayTeam,
      int awayTeamId,
      String date,
      String time,
      int matchday) {
    return {
      'id': id,
      'homeTeam': homeTeam,
      'homeTeamId': homeTeamId,
      'awayTeam': awayTeam,
      'awayTeamId': awayTeamId,
      'date': date,
      'time': time,
      'scoreDisplay': time,
      'status': 'future',
      'matchday': matchday,
      'matchdayInfo': 'Giornata $matchday',
    };
  }

  void _setupTimer(List<Match> upcomingMatches) {
    if (upcomingMatches.isEmpty) return;

    upcomingMatches.sort((a, b) =>
        DateTime.parse(a.utcDate).compareTo(DateTime.parse(b.utcDate)));
    final firstMatchDateTime = DateTime.parse(upcomingMatches[0].utcDate);
    final cutoffTime = firstMatchDateTime.subtract(const Duration(
        minutes: 30)); // Changed to 30 min as per your requirement

    _updateRemainingTime(cutoffTime);
    _timer = Timer.periodic(
        const Duration(seconds: 1), (_) => _updateRemainingTime(cutoffTime));
  }

  void _updateRemainingTime(DateTime cutoffTime) {
    final now = DateTime.now();
    setState(() {
      _timeUntilCutoff =
          now.isBefore(cutoffTime) ? cutoffTime.difference(now) : null;
    });

    if (_timeUntilCutoff == null) {
      _timer?.cancel();
    }
  }

  void _handlePrediction(String matchId, String prediction) {
    if (_timeUntilCutoff == null) return;

    // Find the match
    Map<String, dynamic>? selectedMatch;
    String? selectedMatchDate;

    for (var date in sortedDates) {
      for (var match in matchesByDate[date] ?? []) {
        if (match['id'] == matchId && match['status'] == 'upcoming') {
          selectedMatch = match;
          selectedMatchDate = date;
          break;
        }
      }
      if (selectedMatch != null) break;
    }

    if (selectedMatch == null || selectedMatchDate == null) return;

    setState(() {
      final currentPrediction = selectedMatch!['selectedPrediction'];
      final isBasicPrediction = ['1', 'X', '2'].contains(prediction);
      final isDoubleChance = ['1X', '12', 'X2'].contains(prediction);

      // If this prediction is already selected, deselect it
      if (currentPrediction == prediction) {
        selectedMatch['selectedPrediction'] = null;

        if (isDoubleChance) {
          doubleChancesUsed--;
          _updateMatchAvailability();
        }
      }
      // If selecting a new prediction
      else {
        if (isBasicPrediction) {
          selectedMatch['selectedPrediction'] = prediction;
        } else if (isDoubleChance &&
            doubleChancesUsed < maxDoubleChances &&
            selectedMatch['isEnabled']) {
          // If there's a double chance prediction already, just replace it
          if (currentPrediction != null &&
              ['1X', '12', 'X2'].contains(currentPrediction)) {
            selectedMatch['selectedPrediction'] = prediction;
          } else {
            // New double chance selection
            selectedMatch['selectedPrediction'] = prediction;
            doubleChancesUsed++;
            _updateMatchAvailability();
          }
        }
      }
    });

    HapticFeedback.mediumImpact();
  }

  void _updateMatchAvailability() {
    if (doubleChancesUsed >= maxDoubleChances) {
      // Disable double chances for matches without predictions
      for (var date in sortedDates) {
        for (var match in matchesByDate[date] ?? []) {
          if (match['selectedPrediction'] == null &&
              match['status'] == 'upcoming') {
            match['isEnabled'] = false;
          }
        }
      }
    } else {
      // Enable all upcoming matches
      for (var date in sortedDates) {
        for (var match in matchesByDate[date] ?? []) {
          if (match['status'] == 'upcoming') {
            match['isEnabled'] = true;
          }
        }
      }
    }
  }

  Future<void> _savePredictions() async {
    try {
      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('You need to be logged in to save predictions')),
        );
        return;
      }

      final userCompetitions =
          await UserCompetitionService.getUserCompetitions();
      if (userCompetitions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You need to join a competition first')),
        );
        return;
      }

      final competitionId = userCompetitions[0].id;
      int savedCount = 0;

      for (var date in sortedDates) {
        for (var match in matchesByDate[date] ?? []) {
          if (match['selectedPrediction'] != null &&
              match['status'] == 'upcoming') {
            final matchId = int.parse(match['id']);
            final scores = _getPredictionScores(match['selectedPrediction']);

            await UserCompetitionService.savePrediction(
              competitionId: competitionId,
              matchId: matchId,
              homeScore: scores.home,
              awayScore: scores.away,
            );

            savedCount++;
          }
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved $savedCount predictions!'),
          backgroundColor: Colors.green,
        ),
      );

      HapticFeedback.heavyImpact();
    } catch (e) {
      print('Error saving predictions: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving predictions: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  ({int home, int away}) _getPredictionScores(String prediction) {
    switch (prediction) {
      case '1':
        return (home: 1, away: 0);
      case 'X':
        return (home: 1, away: 1);
      case '2':
        return (home: 0, away: 1);
      case '1X':
        return (home: 1, away: 1);
      case '12':
        return (home: 1, away: 0);
      case 'X2':
        return (home: 0, away: 1);
      default:
        return (home: 0, away: 0);
    }
  }

  bool _hasUpcomingMatches() {
    for (var date in sortedDates) {
      for (var match in matchesByDate[date] ?? []) {
        if (match['status'] == 'upcoming') return true;
      }
    }
    return false;
  }

  double _getTimeProgress() {
    if (_timeUntilCutoff == null) return 1.0;
    final totalDuration = const Duration(hours: 24);
    return 1.0 -
        (_timeUntilCutoff!.inSeconds / totalDuration.inSeconds).clamp(0.0, 1.0);
  }

  Color _getTimeBarColor() {
    if (_timeUntilCutoff == null) return Colors.red;
    return _timeUntilCutoff!.inHours < 5
        ? Colors.red.shade600
        : Colors.green.shade600;
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return 'Predictions Closed';
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Color _getPredictionColor(String prediction) {
    if (['1X', '12', 'X2'].contains(prediction)) {
      return const Color(0xFFFFD700); // Gold for double chances
    }
    switch (prediction) {
      case '1':
        return Colors.blue.shade600;
      case 'X':
        return Colors.grey.shade600;
      case '2':
        return Colors.red.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Image.asset('assets/serie_a_logo.png', height: 24),
            const SizedBox(width: 8),
            const Text('Serie A',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF2C0B4F),
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadData),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: 'Giornata Attuale'),
            Tab(text: 'Giornate Future'),
          ],
        ),
      ),
      backgroundColor: const Color(0xFF1A0B2E),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Current matchday tab
          _isLoading
              ? Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    // Time and Double Chance Remaining
                    _buildHeaderSection(),

                    // Matches List grouped by date
                    Expanded(
                      child: sortedDates.isEmpty
                          ? _buildEmptyState()
                          : _buildMatchesList(),
                    ),

                    // Save Button
                    _buildSaveButton(),
                  ],
                ),

          // Future matchdays tab
          _isFutureLoading
              ? Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    // Future matchdays header
                    Container(
                      width: double.infinity,
                      color: const Color(0xFF2C0B4F).withOpacity(0.7),
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Calendario prossime giornate',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    // Future matches list
                    Expanded(
                      child: sortedFutureDates.isEmpty
                          ? _buildEmptyFutureState()
                          : _buildFutureMatchesList(),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF2C0B4F).withOpacity(0.7),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Giornata $currentMatchday - ${_formatDuration(_timeUntilCutoff)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // Time Progress Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _getTimeProgress(),
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: AlwaysStoppedAnimation<Color>(_getTimeBarColor()),
                minHeight: 8,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Text(
              'Double chances rimaste: ${maxDoubleChances - doubleChancesUsed}',
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.sports_soccer, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'Nessuna partita programmata',
            style: TextStyle(color: Colors.white, fontSize: 18),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFutureState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_month, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'Nessuna partita futura disponibile',
            style: TextStyle(color: Colors.white, fontSize: 18),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMatchesList() {
    return ListView.builder(
      itemCount: sortedDates.length,
      itemBuilder: (context, dateIndex) {
        final date = sortedDates[dateIndex];
        final matchesForDate = matchesByDate[date] ?? [];

        if (matchesForDate.isEmpty) return SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                date,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...matchesForDate.map((match) => _buildMatchRow(match)).toList(),
          ],
        );
      },
    );
  }

  Widget _buildFutureMatchesList() {
    return ListView.builder(
      itemCount: sortedFutureDates.length,
      itemBuilder: (context, dateIndex) {
        final date = sortedFutureDates[dateIndex];
        final matchesForDate = futureMatchesByDate[date] ?? [];

        if (matchesForDate.isEmpty) return SizedBox.shrink();

        // Group matches by matchday
        final Map<int, List<Map<String, dynamic>>> matchdayGroups = {};
        for (var match in matchesForDate) {
          final matchday = match['matchday'] as int;
          if (!matchdayGroups.containsKey(matchday)) {
            matchdayGroups[matchday] = [];
          }
          matchdayGroups[matchday]!.add(match);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                date,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...matchdayGroups.entries.map((entry) {
              final matchday = entry.key;
              final matchesForMatchday = entry.value;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (matchdayGroups.length > 1)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        'Giornata $matchday',
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ...matchesForMatchday
                      .map((match) => _buildFutureMatchRow(match))
                      .toList(),
                ],
              );
            }).toList(),
          ],
        );
      },
    );
  }

  Widget _buildSaveButton() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ElevatedButton(
        onPressed: _hasUpcomingMatches() ? _savePredictions : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFD700),
          foregroundColor: const Color(0xFF2C0B4F),
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 3,
          disabledBackgroundColor: Colors.grey,
        ),
        child: const Text(
          'SALVA PRONOSTICI',
          style: TextStyle(
            color: Color(0xFF2C0B4F),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildMatchRow(Map<String, dynamic> match) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: match['status'] == 'upcoming'
            ? () => _showPredictionDialog(match)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Home Team
              Expanded(
                flex: 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      match['homeTeam'],
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(width: 8),
                    TeamJersey(teamName: match['homeTeam']),
                  ],
                ),
              ),

              // Score or Time
              Expanded(
                flex: 2,
                child: Container(
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Text(
                        match['scoreDisplay'],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: match['status'] == 'live'
                              ? Colors.red
                              : Colors.black,
                        ),
                      ),
                      if (match['status'] == 'finished')
                        Text('Finita',
                            style: TextStyle(fontSize: 12, color: Colors.grey)),
                      if (match['status'] == 'upcoming' &&
                          match['selectedPrediction'] != null)
                        Container(
                          margin: EdgeInsets.only(top: 4),
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getPredictionColor(
                                match['selectedPrediction']),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            match['selectedPrediction'],
                            style: TextStyle(
                              color: ['1X', '12', 'X2']
                                      .contains(match['selectedPrediction'])
                                  ? Colors.black
                                  : Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Away Team
              Expanded(
                flex: 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    TeamJersey(teamName: match['awayTeam']),
                    SizedBox(width: 8),
                    Text(
                      match['awayTeam'],
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFutureMatchRow(Map<String, dynamic> match) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Home Team
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    match['homeTeam'],
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(width: 8),
                  TeamJersey(teamName: match['homeTeam']),
                ],
              ),
            ),

            // Time
            Expanded(
              flex: 2,
              child: Container(
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Text(
                      match['time'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      'Giornata ${match['matchday']}',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),

            // Away Team
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  TeamJersey(teamName: match['awayTeam']),
                  SizedBox(width: 8),
                  Text(
                    match['awayTeam'],
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPredictionDialog(Map<String, dynamic> match) {
    final basicPredictions = ['1', 'X', '2'];
    final doubleChancePredictions = ['1X', '12', 'X2'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Column(
          children: [
            Text(
              '${match['homeTeam']} vs ${match['awayTeam']}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            Text(
              '${match['date']} - ${match['time']}',
              style: TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Basic Predictions Row (1, X, 2)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: basicPredictions.map((prediction) {
                final isSelected = match['selectedPrediction'] == prediction;
                return SizedBox(
                  width: 70,
                  height: 70,
                  child: ElevatedButton(
                    onPressed: () {
                      _handlePrediction(match['id'], prediction);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSelected
                          ? _getPredictionColor(prediction)
                          : _getPredictionColor(prediction).withOpacity(0.5),
                      padding: EdgeInsets.zero,
                      shape: CircleBorder(),
                      elevation: isSelected ? 5 : 2,
                    ),
                    child: Text(
                      prediction,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 16),

            // Double Chance heading
            Text(
              'Double Chance (${maxDoubleChances - doubleChancesUsed} rimaste)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            SizedBox(height: 8),

            // Double Chance Row (1X, 12, X2)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: doubleChancePredictions.map((prediction) {
                final isSelected = match['selectedPrediction'] == prediction;
                final isEnabled = match['isEnabled'] || isSelected;

                return SizedBox(
                  width: 70,
                  height: 40,
                  child: ElevatedButton(
                    onPressed: isEnabled
                        ? () {
                            _handlePrediction(match['id'], prediction);
                            Navigator.pop(context);
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSelected
                          ? const Color(0xFFFFD700)
                          : Colors.purple.shade700,
                      padding: EdgeInsets.zero,
                      disabledBackgroundColor: Colors.grey.shade400,
                      elevation: isSelected ? 5 : 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      prediction,
                      style: TextStyle(
                        color:
                            isSelected ? const Color(0xFF2C0B4F) : Colors.white,
                        fontSize: 16,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annulla'),
          ),
          if (match['selectedPrediction'] != null)
            TextButton(
              onPressed: () {
                _handlePrediction(match['id'], match['selectedPrediction']);
                Navigator.pop(context);
              },
              child: Text('Rimuovi'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
            ),
        ],
      ),
    );
  }
}
