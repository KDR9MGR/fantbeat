import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MyCompetitionsScreen extends StatefulWidget {
  const MyCompetitionsScreen({Key? key}) : super(key: key);

  @override
  _MyCompetitionsScreenState createState() => _MyCompetitionsScreenState();
}

class _MyCompetitionsScreenState extends State<MyCompetitionsScreen> {
  List<dynamic> _competitions = [];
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
      // Get user ID from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final userProfileStr = prefs.getString('user_profile');

      if (userProfileStr != null) {
        final userProfile = json.decode(userProfileStr);
        final userId = userProfile['id'];

        print('Fetching competitions for user ID: $userId');

        // Fetch user competitions
        final response = await http.get(
          Uri.parse(
              'https://fantabet.aiserviceshop.com/user_competitions.php?user_id=$userId'),
        );

        print('Response status code: ${response.statusCode}');
        print('Response body: ${response.body}');

        if (response.statusCode == 200) {
          final data = json.decode(response.body);

          if (data['status'] == 'success') {
            setState(() {
              _competitions = data['competitions'] ?? [];
              _isLoading = false;
            });
          } else {
            setState(() {
              _errorMessage = data['message'] ?? 'Failed to load competitions';
              _isLoading = false;
            });
          }
        } else {
          setState(() {
            _errorMessage = 'Server error. Please try again.';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = 'User profile not found. Please log in again.';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching competitions: $e');
      setState(() {
        _errorMessage = 'Network error: ${e.toString()}';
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
                                competition['competition_name'] ??
                                    'Unnamed Competition',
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
                                    'Double Chances: ${competition['double_chances'] ?? 'N/A'}',
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Admin: ${competition['admin_name'] ?? 'Unknown'}',
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Public: ${competition['is_public'] == '1' ? 'Yes' : 'No'}',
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
