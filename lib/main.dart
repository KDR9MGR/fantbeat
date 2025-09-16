import 'package:fantaschedina/screens/my_competitions.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fantaschedina/screens/login_screen.dart';
import 'package:fantaschedina/screens/home_screen.dart';
import 'package:fantaschedina/screens/predictions_screen.dart';
import 'package:fantaschedina/screens/competition_management_screen.dart';
import 'package:fantaschedina/screens/profile_screen.dart';
import 'package:fantaschedina/screens/serie_a_standings_screen.dart';
import 'package:fantaschedina/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fantaschedina/services/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: SupabaseConfig.projectUrl,
    anonKey: SupabaseConfig.anonKey,
  );
  
  runApp(const FantaSchedina());
}

class FantaSchedina extends StatelessWidget {
  const FantaSchedina({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FantaSchedina',
      theme: ThemeData(
        primaryColor: const Color(0xFF2C0B4F),
        scaffoldBackgroundColor: const Color(0xFF1A0B2E),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2C0B4F),
          primary: const Color(0xFFFFD700), // Gold
          secondary: const Color(0xFF9747FF), // Purple
          background: const Color(0xFF1A0B2E), // Dark purple
          onPrimary: const Color(0xFF2C0B4F), // Dark purple
          onSecondary: Colors.white,
          onBackground: Colors.white,
        ),
        textTheme: GoogleFonts.poppinsTextTheme(
          Theme.of(context).textTheme.apply(
                bodyColor: Colors.white,
                displayColor: Colors.white,
              ),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFF2C0B4F),
          elevation: 0,
          titleTextStyle: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFD700), // Gold
            foregroundColor: const Color(0xFF2C0B4F), // Purple
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: Color(0xFFFFD700), // Gold
          unselectedLabelColor: Colors.white70,
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(
              color: Color(0xFFFFD700), // Gold
              width: 2,
            ),
          ),
        ),
      ),
      // Define named routes for navigation
      routes: {
        '/login': (context) => const LoginScreen(),
        '/main': (context) => const MainLayout(),
      },
      home: FutureBuilder<bool>(
        future: _checkAuthStatus(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          final bool isLoggedIn = snapshot.data ?? false;
          return isLoggedIn ? const MainLayout() : const LoginScreen();
        },
      ),
    );
  }

  // Enhanced auth check that verifies both token existence and validity
  Future<bool> _checkAuthStatus() async {
    try {
      // First check if user is logged in using AuthService
      bool isLoggedIn = await AuthService.isLoggedIn();

      if (!isLoggedIn) {
        return false;
      }

      // If logged in according to AuthService, do additional verification
      final prefs = await SharedPreferences.getInstance();

      // Check if user profile exists
      final profileStr = prefs.getString('user_profile');
      if (profileStr == null || profileStr.isEmpty) {
        return false;
      }

      // You could add additional checks here, such as token expiration

      return true;
    } catch (e) {
      print('Error checking auth status: $e');
      return false;
    }
  }
}

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  _MainLayoutState createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  // Remove const from screens that don't have const constructors
  final List<Widget> _screens = [
    HomeScreen(),
    PredictionsScreen(),
    SerieAStandingsScreen(),
    MyCompetitionsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Add listener to detect if user gets logged out from any screen
    _checkAuthStatusPeriodically();
  }

  void _checkAuthStatusPeriodically() {
    // You could implement periodic checks here if needed
    // Checking token expiration periodically
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    _pageController.jumpToPage(index);
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        backgroundColor: const Color(0xFF2C0B4F),
        selectedItemColor: const Color(0xFFFFD700), // Gold
        unselectedItemColor: Colors.white70,
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 12, // Adjust selected label font size
        unselectedFontSize: 10, // Adjust unselected label font size
        iconSize: 24, // Adjust icon size
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_score),
            label: 'Predictions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Serie A',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Competitions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
