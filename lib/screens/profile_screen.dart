import 'dart:convert';
import 'package:flutter/material.dart';
import 'profile_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ProfileScreen extends StatefulWidget {
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _userProfile = {};

  // Statistics placeholders (will be replaced with actual data from the API)
  Map<String, dynamic> _userStats = {
    'competitions': 0,
    'totalPoints': 0,
    'rank': 'N/A',
    'winRate': '0%',
  };

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Try to get cached user profile first
      final cachedProfile = await _getCachedUserProfile();

      if (cachedProfile != null) {
        setState(() {
          _userProfile = cachedProfile;
        });
      }

      // Get user ID from cached profile
      final userId = cachedProfile?['id'] ?? '';

      if (userId.toString().isNotEmpty) {
        // Fetch fresh user data from API
        final freshData = await _fetchUserInfo(userId.toString());
        if (freshData != null) {
          setState(() {
            _userProfile = freshData;
          });

          // Update the cache with fresh data
          await _saveCachedUserProfile(freshData);
        }
      }
    } catch (e) {
      print('Error loading profile: $e');
      // Show error message if needed
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<Map<String, dynamic>?> _getCachedUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileStr = prefs.getString('user_profile');
      if (profileStr != null) {
        return jsonDecode(profileStr) as Map<String, dynamic>;
      }
    } catch (e) {
      print('Error getting cached profile: $e');
    }
    return null;
  }

  Future<void> _saveCachedUserProfile(Map<String, dynamic> profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_profile', jsonEncode(profile));
    } catch (e) {
      print('Error saving profile to cache: $e');
    }
  }

  Future<Map<String, dynamic>?> _fetchUserInfo(String userId) async {
    try {
      final uri = Uri.parse(
          'https://fantabet.aiserviceshop.com/get_user_info.php?user_id=$userId');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'success' && data['user'] != null) {
          return data['user'];
        }
      }
    } catch (e) {
      print('Error fetching user info: $e');
    }
    return null;
  }

  Future<void> _logout() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get shared preferences instance
      final prefs = await SharedPreferences.getInstance();

      // Clear all authentication data
      await prefs.remove('user_token');
      await prefs.remove('user_profile');

      // Clear any registration data
      await prefs.remove('last_registration_name');
      await prefs.remove('last_registration_email');
      await prefs.remove('last_registration_date');
      await prefs.remove('registration_completed');

      // Set explicit logout flag
      await prefs.setBool('is_logged_in', false);

      // Optional: Call logout API if needed
      // try {
      //   final response = await http.post(
      //     Uri.parse('https://fantabet.aiserviceshop.com/logout.php'),
      //     body: {
      //       'user_id': _userProfile['id']?.toString() ?? '',
      //     },
      //   );
      //   print('Logout API response: ${response.body}');
      // } catch (e) {
      //   print('Error with logout API: $e');
      //   // Continue with local logout even if API call fails
      // }

      // Reset local state
      setState(() {
        _userProfile = {};
        _userStats = {
          'competitions': 0,
          'totalPoints': 0,
          'rank': 'N/A',
          'winRate': '0%',
        };
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logged out successfully'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

      // Small delay to allow the SnackBar to be visible
      await Future.delayed(const Duration(milliseconds: 500));

      // Navigate to login screen and clear the navigation stack
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    } catch (e) {
      print('Error during logout: $e');

      // Show error message if something went wrong
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // If we're still on this screen for some reason, reset loading state
      if (mounted) {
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
        title: Text('Profile'),
        backgroundColor: Theme.of(context).primaryColor,
        actions: [
          IconButton(
            icon: Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => SettingsScreen()),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildProfileHeader(),
                    SizedBox(height: 30),
                    _buildStatsSection(),
                    SizedBox(height: 30),
                    _buildActionButtons(context),
                    SizedBox(height: 20),
                    _buildLogoutButton(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProfileHeader() {
    return Row(
      children: [
        SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _userProfile['name'] ?? 'User',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade900,
                ),
              ),
              if (_userProfile['email'] != null)
                Text(
                  _userProfile['email'],
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                ),
              Text(
                'Competitions: ${_userStats['competitions']}',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 5,
            blurRadius: 7,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildStatRow('Total Points', '${_userStats['totalPoints']}'),
          Divider(),
          _buildStatRow('Current Rank', _userStats['rank']),
          Divider(),
          _buildStatRow('Win Rate', _userStats['winRate']),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        _buildActionButton(
          context,
          'Settings',
          Icons.settings,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => SettingsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return Container(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Theme.of(context).primaryColor),
        label: Text(
          label,
          style: TextStyle(fontSize: 18, color: Colors.black87),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Container(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _logout,
        child: Text(
          'Logout',
          style: TextStyle(fontSize: 18),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.redAccent,
          padding: EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }
}
