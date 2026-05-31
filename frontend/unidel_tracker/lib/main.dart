import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'database_initializer.dart';
import 'ui/dashboard_screen.dart';
import 'ui/sport_selection_screen.dart';
import 'utils/solarized_theme.dart';
import 'services/tracking_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await initializeDatabaseFactory();

  // Initialize tracking service
  final trackingService = TrackingService();
  await trackingService.initializeService();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TrackingProvider()),
      ],
      child: MaterialApp(
        title: 'UNIDEL Activity Tracker',
        theme: SolarizedDarkTheme.theme,
        home: const StartupSplashScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class StartupSplashScreen extends StatefulWidget {
  const StartupSplashScreen({Key? key}) : super(key: key);

  @override
  State<StartupSplashScreen> createState() => _StartupSplashScreenState();
}

class _StartupSplashScreenState extends State<StartupSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..forward();

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SportSelectionScreen()),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SolarizedDark.bgPrimary,
      body: Center(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _controller, curve: Curves.easeIn),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      SolarizedDark.primary.withOpacity(0.35),
                      SolarizedDark.cyan.withOpacity(0.15),
                    ],
                  ),
                ),
                child: Icon(
                  Icons.sports_score,
                  color: SolarizedDark.primary,
                  size: 64,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'UNIDEL Sports Tracker',
                style: TextStyle(
                  color: SolarizedDark.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Loading your activity hub...',
                style: TextStyle(
                  color: SolarizedDark.textSecondary,
                  fontSize: 14,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final TextEditingController _userIdController = TextEditingController();
  final TextEditingController _deviceIdController = TextEditingController();
  final TextEditingController _athleteNameController = TextEditingController();
  final TextEditingController _coachIdController = TextEditingController();
  final TextEditingController _coachNameController = TextEditingController();
  late AnimationController _fadeController;
  late AnimationController _slideController;
  String _selectedSport = 'football';

  @override
  void initState() {
    super.initState();
    // Set initial values for quick startup.
    _userIdController.text = 'user_001';
    _deviceIdController.text = 'device_android_001';
    _athleteNameController.text = 'Athlete 001';
    _coachIdController.text = 'coach_001';
    _coachNameController.text = 'Coach Ada';
    
    // Setup animations
    _fadeController = AnimationController(duration: const Duration(milliseconds: 800), vsync: this);
    _slideController = AnimationController(duration: const Duration(milliseconds: 600), vsync: this);
    
    // Start animations
    Future.delayed(const Duration(milliseconds: 200), () {
      _fadeController.forward();
      _slideController.forward();
    });
  }

  @override
  void dispose() {
    _userIdController.dispose();
    _deviceIdController.dispose();
    _athleteNameController.dispose();
    _coachIdController.dispose();
    _coachNameController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SolarizedDark.bgPrimary,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: FadeTransition(
              opacity: Tween<double>(begin: 0, end: 1).animate(_fadeController),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 24),
                  
                  // Animated logo
                  SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, -0.5), end: Offset.zero)
                        .animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut)),
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.5, end: 1.0)
                          .animate(CurvedAnimation(parent: _slideController, curve: Curves.elasticOut)),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              SolarizedDark.primary.withOpacity(0.3),
                              SolarizedDark.cyan.withOpacity(0.1),
                            ],
                          ),
                        ),
                        child: Icon(
                          Icons.track_changes,
                          size: 80,
                          color: SolarizedDark.primary,
                        ),
                      ),
                    ),
                  ),
                  
                  SizedBox(height: 32),
                  
                  // Title
                  Text(
                    'UNIDEL Activity Tracker',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: SolarizedDark.textPrimary,
                      letterSpacing: 0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  SizedBox(height: 8),
                  
                  // Subtitle
                  Text(
                    'Real-Time Physical Activity Tracking',
                    style: TextStyle(
                      fontSize: 14,
                      color: SolarizedDark.cyan,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  SizedBox(height: 12),
                  
                  // Location badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: SolarizedDark.base02,
                      border: Border.all(color: SolarizedDark.cyan, width: 1.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 16,
                          color: SolarizedDark.cyan,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Agbor, Nigeria',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolarizedDark.cyan,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: 48),
                  
                  // User ID Input
                  _buildTextField(
                    controller: _userIdController,
                    label: 'User ID',
                    hint: 'Enter your user ID',
                    icon: Icons.person,
                  ),
                  
                  SizedBox(height: 16),

                  _buildTextField(
                    controller: _athleteNameController,
                    label: 'Athlete Name',
                    hint: 'Enter athlete display name',
                    icon: Icons.badge,
                  ),

                  SizedBox(height: 16),
                  
                  // Device ID Input
                  _buildTextField(
                    controller: _deviceIdController,
                    label: 'Device ID',
                    hint: 'Enter your device ID',
                    icon: Icons.phone_iphone,
                  ),

                  SizedBox(height: 16),

                  _buildTextField(
                    controller: _coachIdController,
                    label: 'Coach ID',
                    hint: 'Assign a supervising coach ID',
                    icon: Icons.groups,
                  ),

                  SizedBox(height: 16),

                  _buildTextField(
                    controller: _coachNameController,
                    label: 'Coach Name',
                    hint: 'Enter coach display name',
                    icon: Icons.sports,
                  ),

                  SizedBox(height: 16),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: SolarizedDark.base02,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SolarizedDark.base01, width: 1),
                    ),
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedSport,
                      dropdownColor: SolarizedDark.base02,
                      decoration: InputDecoration(
                        labelText: 'Sport',
                        labelStyle: TextStyle(color: SolarizedDark.textSecondary),
                        prefixIcon: Icon(Icons.sports_soccer, color: SolarizedDark.cyan),
                        border: InputBorder.none,
                      ),
                      style: TextStyle(color: SolarizedDark.textPrimary),
                      items: const [
                        DropdownMenuItem(value: 'football', child: Text('Football')),
                        DropdownMenuItem(value: 'athletics', child: Text('Athletics')),
                        DropdownMenuItem(value: 'basketball', child: Text('Basketball')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedSport = value;
                        });
                      },
                    ),
                  ),
                  
                  SizedBox(height: 32),
                  
                  // Enhanced Start Button
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          SolarizedDark.success,
                          SolarizedDark.cyan,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: SolarizedDark.success.withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final userId = _userIdController.text.trim();
                        final athleteName = _athleteNameController.text.trim();
                        final deviceId = _deviceIdController.text.trim();
                        final coachId = _coachIdController.text.trim();
                        final coachName = _coachNameController.text.trim();
                        
                        if (userId.isEmpty || athleteName.isEmpty || deviceId.isEmpty) {
                          _showSnackBar('User ID, athlete name, and device ID are required', isError: true);
                          return;
                        }
                        
                        _showSnackBar('Initializing tracker...', isError: false);
                        
                        Future.delayed(const Duration(milliseconds: 500), () {
                          if (!mounted) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DashboardScreen(
                                userId: userId,
                                deviceId: deviceId,
                                athleteName: athleteName,
                                coachId: coachId.isEmpty ? null : coachId,
                                coachName: coachName.isEmpty ? null : coachName,
                                activityType: _selectedSport,
                              ),
                            ),
                          );
                        });
                      },
                      icon: const Icon(Icons.play_arrow, size: 24),
                      label: Text(
                        'START TRACKING',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: SolarizedDark.base3,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  
                  SizedBox(height: 24),
                  
                  // Info Box with enhanced design
                  _buildInfoBox(),
                  
                  SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        style: TextStyle(color: SolarizedDark.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: SolarizedDark.cyan),
          suffixIcon: controller.text.isNotEmpty
              ? Icon(Icons.check_circle, color: SolarizedDark.success, size: 20)
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: SolarizedDark.base01, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: SolarizedDark.base01, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: SolarizedDark.primary, width: 2),
          ),
          filled: true,
          fillColor: SolarizedDark.base02,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SolarizedDark.base02,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SolarizedDark.cyan, width: 1),
        boxShadow: [
          BoxShadow(
            color: SolarizedDark.cyan.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Features',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: SolarizedDark.primary,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: 12),
          _buildFeatureItem('⚡ Real-time location tracking'),
          _buildFeatureItem('📱 Offline capability with sync'),
          _buildFeatureItem('🧑‍🤝‍🧑 Coach-assigned athlete sessions'),
          _buildFeatureItem('🔋 Foreground-ready background GPS'),
          _buildFeatureItem('🗺️ Geofence detection'),
          _buildFeatureItem('❤️ Wearable sensor hooks'),
          _buildFeatureItem('☁️ Cloud synchronization'),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            text.substring(0, 2),
            style: const TextStyle(fontSize: 16),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              text.substring(2),
              style: TextStyle(
                fontSize: 13,
                color: SolarizedDark.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? SolarizedDark.base3 : SolarizedDark.base03,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: isError ? SolarizedDark.error : SolarizedDark.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(milliseconds: 2000),
      ),
    );
  }
}
