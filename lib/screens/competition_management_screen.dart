import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

// Join Competition Screen
class JoinCompetitionScreen extends StatefulWidget {
  @override
  _JoinCompetitionScreenState createState() => _JoinCompetitionScreenState();
}

class _JoinCompetitionScreenState extends State<JoinCompetitionScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _invitationCodeController =
      TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isLoadingPublicCompetitions = true;
  String? _errorMessage;

  List<Map<String, dynamic>> _publicCompetitions = [];
  List<Map<String, dynamic>> _filteredCompetitions = [];

  @override
  void initState() {
    super.initState();
    _fetchPublicCompetitions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _passwordController.dispose();
    _invitationCodeController.dispose();
    super.dispose();
  }

  Future<void> _fetchPublicCompetitions() async {
    setState(() {
      _isLoadingPublicCompetitions = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
            'https://fantabet.aiserviceshop.com/get_public_competitions.php'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        setState(() {
          _publicCompetitions =
              data.map((item) => item as Map<String, dynamic>).toList();
          _filteredCompetitions = List.from(_publicCompetitions);
          _isLoadingPublicCompetitions = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load competitions';
          _isLoadingPublicCompetitions = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error: ${e.toString()}';
        _isLoadingPublicCompetitions = false;
      });
    }
  }

  void _filterCompetitions(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredCompetitions = List.from(_publicCompetitions);
      } else {
        _filteredCompetitions = _publicCompetitions
            .where((comp) => comp['competition_name']
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  Future<void> _joinCompetitionByPassword(String password) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      print('Attempting to get competition by password: $password');

      final response = await http.post(
        Uri.parse(
            'https://fantabet.aiserviceshop.com/get_competition_by_password.php'),
        body: {
          'competition_password': password,
        },
      );

      print('Response status code: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Parsed data: $data');

        if (data['status'] == 'success') {
          // Get competition details
          final competitionName = data['competition']['competition_name'];
          final doubleChances = data['competition']['double_chances'];
          final isPublic = data['competition']['is_public'];

          print(
              'Competition details - Name: $competitionName, Double Chances: $doubleChances, Public: $isPublic');

          // Get user profile from cache
          final prefs = await SharedPreferences.getInstance();
          final userProfileStr = prefs.getString('user_profile');

          if (userProfileStr != null) {
            final userProfile = json.decode(userProfileStr);
            final userId = userProfile['id'];
            print('User profile found: $userId');

            // Prepare the join competition request body
            final Map<String, dynamic> joinBody = {
              "user_id": userId,
              "competition_password": password
            };

            // Convert to JSON string
            final String jsonBody = json.encode(joinBody);

            // Join the competition
            final joinResponse = await http.post(
              Uri.parse(
                  'https://fantabet.aiserviceshop.com/join_competition.php'),
              headers: {
                'Content-Type': 'application/json',
              },
              body: jsonBody,
            );

            print('Join response status code: ${joinResponse.statusCode}');
            print('Join response body: ${joinResponse.body}');

            final joinData = json.decode(joinResponse.body);

            if (joinData['status'] == 'success') {
              // Clear any error messages
              setState(() {
                _errorMessage = null;
              });

              // Show success dialog
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (BuildContext context) {
                  return AlertDialog(
                    title: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 28),
                        SizedBox(width: 10),
                        Text('Success!'),
                      ],
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('You have successfully joined:'),
                        SizedBox(height: 10),
                        Text(
                          competitionName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 15),
                        Text(
                          'Double Chances: $doubleChances',
                          style: TextStyle(fontSize: 14),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'You can now view and participate in this competition from your competitions list.',
                          style: TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    actions: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD700),
                          foregroundColor: const Color(0xFF2C0B4F),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          // Refresh competitions list to show newly joined competition
                          _fetchPublicCompetitions();
                        },
                        child: Text('Got it!'),
                      ),
                    ],
                  );
                },
              );
            } else {
              // Log join failure
              print('Failed to join competition: ${joinData['message']}');

              // Show error in an alert dialog
              setState(() {
                _errorMessage =
                    joinData['message'] ?? 'Failed to join competition';
              });

              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return AlertDialog(
                    title: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red, size: 28),
                        SizedBox(width: 10),
                        Text('Join Failed'),
                      ],
                    ),
                    content: Text(_errorMessage!),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: Text('OK'),
                      ),
                    ],
                  );
                },
              );
            }
          } else {
            print('User profile not found');

            setState(() {
              _errorMessage = 'User profile not found. Please log in again.';
            });

            // Show login error dialog
            showDialog(
              context: context,
              builder: (BuildContext context) {
                return AlertDialog(
                  title: Row(
                    children: [
                      Icon(Icons.account_circle,
                          color: Colors.orange, size: 28),
                      SizedBox(width: 10),
                      Text('Authentication Required'),
                    ],
                  ),
                  content: Text(
                      'Your session appears to have expired. Please log in again to join this competition.'),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // Optionally navigate to login screen
                        Navigator.of(context).pushNamedAndRemoveUntil(
                            '/login', (route) => false);
                      },
                      child: Text('Log In'),
                    ),
                  ],
                );
              },
            );
          }
        } else {
          // Log competition password verification failure
          print('Failed to verify competition password: ${data['message']}');

          setState(() {
            _errorMessage = data['message'] ?? 'Wrong competition code';
          });

          // Show invalid password dialog
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Row(
                  children: [
                    Icon(Icons.lock, color: Colors.red, size: 28),
                    SizedBox(width: 10),
                    Text('Invalid Password'),
                  ],
                ),
                content: Text(
                    'The competition password you entered is incorrect. Please try again.'),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: Text('OK'),
                  ),
                ],
              );
            },
          );
        }
      } else {
        // Log server error
        print('Server error: ${response.statusCode}, Body: ${response.body}');

        setState(() {
          _errorMessage = 'Server error. Please try again.';
        });

        // Show server error dialog
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Row(
                children: [
                  Icon(Icons.cloud_off, color: Colors.grey, size: 28),
                  SizedBox(width: 10),
                  Text('Server Error'),
                ],
              ),
              content: Text(
                  'Unable to connect to the server. Please check your internet connection and try again.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text('OK'),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      // Log any unexpected errors
      print('Unexpected error: $e');

      setState(() {
        _errorMessage = 'Network error: ${e.toString()}';
      });

      // Show network error dialog
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.signal_wifi_off, color: Colors.red, size: 28),
                SizedBox(width: 10),
                Text('Network Error'),
              ],
            ),
            content: Text(
                'There was a problem connecting to the server. Please check your internet connection and try again.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: Text('OK'),
              ),
            ],
          );
        },
      );
    } finally {
      setState(() {
        _isLoading = false;
      });

      // Clear the password fields
      _passwordController.clear();
      _invitationCodeController.clear();
    }
  }

  void _showJoinDialog(Map<String, dynamic> competition) {
    // Reset error message
    setState(() {
      _errorMessage = null;
    });

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Join ${competition['competition_name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Please enter the competition password:'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
            ),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _passwordController.clear();
            },
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () {
                    Navigator.pop(context);
                    _joinCompetitionByPassword(_passwordController.text);
                  },
            child: _isLoading
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : Text('Join'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Join a Competition'),
        backgroundColor: const Color(0xFF2C0B4F),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Error message
          if (_errorMessage != null &&
              !_errorMessage!.contains('Network error'))
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _filterCompetitions,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search competitions...',
                hintStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                fillColor: const Color(0xFF2C0B4F).withOpacity(0.6),
                filled: true,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.white38),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: const Color(0xFFFFD700), // Gold
                    width: 2,
                  ),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white70),
                        onPressed: () {
                          _searchController.clear();
                          _filterCompetitions('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Join by Password/Code
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: OutlinedButton(
              onPressed: () {
                // Show dialog to enter invitation code
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Join by Competition Password'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _invitationCodeController,
                          decoration: InputDecoration(
                            hintText: 'Enter competition password',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                Navigator.pop(context);
                                _joinCompetitionByPassword(
                                    _invitationCodeController.text);
                              },
                        child: _isLoading
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text('Join'),
                      ),
                    ],
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: const Color(0xFFFFD700)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                foregroundColor: const Color(0xFFFFD700),
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('JOIN BY COMPETITION PASSWORD'),
            ),
          ),
          const SizedBox(height: 16),

          // Create New Competition
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CreateCompetitionScreen(),
                  ),
                ).then((_) {
                  // Refresh competitions list when returning from create screen
                  _fetchPublicCompetitions();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD700),
                foregroundColor: const Color(0xFF2C0B4F),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('CREATE NEW COMPETITION'),
            ),
          ),
          const SizedBox(height: 24),

          // Competition List Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Public Competitions',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Competition List
          Expanded(
            child: _isLoadingPublicCompetitions
                ? Center(child: CircularProgressIndicator())
                : _filteredCompetitions.isEmpty
                    ? Center(
                        child: Text(
                          'No competitions found',
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredCompetitions.length,
                        itemBuilder: (context, index) {
                          final competition = _filteredCompetitions[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            color: const Color(0xFF2C0B4F).withOpacity(0.6),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              title: Text(
                                competition['competition_name'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Double Chances: ${competition['double_chances']}',
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                              trailing: ElevatedButton(
                                onPressed: () => _showJoinDialog(competition),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFD700),
                                  foregroundColor: const Color(0xFF2C0B4F),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text('JOIN'),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      backgroundColor: const Color(0xFF1A0B2E),
    );
  }
}

// Create Competition Screen
class CreateCompetitionScreen extends StatefulWidget {
  @override
  _CreateCompetitionScreenState createState() =>
      _CreateCompetitionScreenState();
}

class _CreateCompetitionScreenState extends State<CreateCompetitionScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  int _doubleChances = 2;
  bool _publicCompetition = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createCompetition() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        // Get user profile from cache
        final prefs = await SharedPreferences.getInstance();
        final userProfileStr = prefs.getString('user_profile');

        if (userProfileStr != null) {
          final userProfile = json.decode(userProfileStr);

          // Create competition
          final response = await http.post(
            Uri.parse('https://fantabet.aiserviceshop.com/add_competition.php'),
            body: {
              'competition_name': _nameController.text,
              'competition_password': _passwordController.text,
              'double_chances': _doubleChances.toString(),
              'is_public': _publicCompetition ? '1' : '0',
              'admin_id': userProfile['id'].toString(),
            },
          );

          final data = json.decode(response.body);

          if (data['status'] == 'success') {
            // Success message
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Competition created successfully!'),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            setState(() {
              _errorMessage = data['message'] ?? 'Failed to create competition';
            });
          }
        } else {
          setState(() {
            _errorMessage = 'User profile not found. Please log in again.';
          });
        }
      } catch (e) {
        setState(() {
          _errorMessage = 'Network error: ${e.toString()}';
        });
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Competition'),
        backgroundColor: const Color(0xFF2C0B4F),
        elevation: 0,
      ),
      backgroundColor: const Color(0xFF1A0B2E),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Create Your Football Prediction League',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You\'ll be the admin of this competition',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 32),

              // Error message
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              // Competition Name
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Competition Name',
                  labelStyle: const TextStyle(color: Colors.white70),
                  prefixIcon: const Icon(
                    Icons.emoji_events,
                    color: Colors.white70,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white38),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFFFFD700), // Gold
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 2,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a competition name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Competition Password
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Competition Password',
                  labelStyle: const TextStyle(color: Colors.white70),
                  prefixIcon: const Icon(
                    Icons.lock,
                    color: Colors.white70,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: Colors.white70,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white38),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFFFFD700), // Gold
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 2,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a password';
                  }
                  if (value.length < 4) {
                    return 'Password must be at least 4 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Double Chances Setting
              Text(
                'Double Chances Per Matchday',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'How many double chances (1X, 12, X2) can each player use per matchday?',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Slider(
                value: _doubleChances.toDouble(),
                min: 0,
                max: 5,
                divisions: 5,
                label: _doubleChances.toString(),
                activeColor: const Color(0xFFFFD700),
                inactiveColor: Colors.white24,
                thumbColor: const Color(0xFFFFD700),
                onChanged: (value) {
                  setState(() {
                    _doubleChances = value.toInt();
                  });
                },
              ),
              Center(
                child: Text(
                  _doubleChances.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Public/Private Competition
              SwitchListTile(
                title: Text(
                  'Public Competition',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  'If enabled, your competition will be visible in the public list',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                value: _publicCompetition,
                onChanged: (value) {
                  setState(() {
                    _publicCompetition = value;
                  });
                },
                activeColor: const Color(0xFFFFD700),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 32),

              // Create Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createCompetition,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD700), // Gold
                    foregroundColor: const Color(0xFF2C0B4F), // Purple
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? CircularProgressIndicator(
                          color: Color(0xFF2C0B4F),
                        )
                      : const Text(
                          'CREATE COMPETITION',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
