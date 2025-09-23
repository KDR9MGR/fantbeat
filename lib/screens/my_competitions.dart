import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/user_competition_service.dart';
import '../services/auth_service.dart';
import '../models/football_data_models.dart';

class MyCompetitionsScreen extends StatefulWidget {
  const MyCompetitionsScreen({Key? key}) : super(key: key);

  @override
  _MyCompetitionsScreenState createState() => _MyCompetitionsScreenState();
}

class _MyCompetitionsScreenState extends State<MyCompetitionsScreen> {
  List<UserCompetition> _competitions = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchUserCompetitions();
  }

  Future<void> _fetchUserCompetitions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get user profile to check if logged in
      final userProfile = await AuthService.getUserProfile();
      
      if (userProfile != null) {
        print('Fetching competitions for user ID: ${userProfile['id']}');

        // Fetch user competitions using local service
        final competitions = await UserCompetitionService.getUserCompetitions();

        setState(() {
          _competitions = competitions;
          _isLoading = false;
        });

        print('Found ${competitions.length} competitions');
      } else {
        setState(() {
          _errorMessage = 'User profile not found. Please log in again.';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching competitions: $e');
      setState(() {
        _errorMessage = 'Error loading competitions: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My Competitions',
          style: GoogleFonts.roboto(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF2C0B4F),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _fetchUserCompetitions,
          ),
        ],
      ),
      backgroundColor: const Color(0xFF1A0B2E),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.white, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchUserCompetitions,
                        child: Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _competitions.isEmpty
                  ? Center(
                      child: Text(
                        'You are not in any competitions yet.',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchUserCompetitions,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _competitions.length,
                        itemBuilder: (context, index) {
                          final competition = _competitions[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            color: const Color(0xFF2C0B4F).withOpacity(0.6),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              title: Text(
                                competition.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 8),
                                  Text(
                                    'Description: ${competition.description}',
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Members: ${competition.members.length}',
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Invite Code: ${competition.inviteCode}',
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                              trailing: ElevatedButton(
                                onPressed: () {
                                  // TODO: Implement competition details view
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Competition details coming soon!'),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFD700),
                                  foregroundColor: const Color(0xFF2C0B4F),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text('Details'),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
