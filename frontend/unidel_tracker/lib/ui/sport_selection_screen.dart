import 'package:flutter/material.dart';
import '../utils/solarized_theme.dart';
import 'dashboard_screen.dart';

class SportSelectionScreen extends StatefulWidget {
  const SportSelectionScreen({Key? key}) : super(key: key);

  @override
  State<SportSelectionScreen> createState() => _SportSelectionScreenState();
}

class _SportSelectionScreenState extends State<SportSelectionScreen> with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  int _selectedIndex = 1;

  final List<Map<String, dynamic>> sports = [
    {
      'name': 'Football',
      'icon': Icons.sports_soccer,
      'accent': const Color(0xFF3DDC97),
      'description': 'Sprint zones, stamina load, and quick transitions.',
      'emoji': '⚽',
    },
    {
      'name': 'Athletics',
      'icon': Icons.directions_run,
      'accent': const Color(0xFF00F5B0),
      'description': 'Monitor pace, interval bursts, and endurance consistency.',
      'emoji': '🏃',
    },
    {
      'name': 'Basketball',
      'icon': Icons.sports_basketball,
      'accent': const Color(0xFFFFB020),
      'description': 'Track court bursts, jump load, and defensive movement.',
      'emoji': '🏀',
    },
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sport = sports[_selectedIndex];
    final accent = sport['accent'] as Color;

    return Scaffold(
      backgroundColor: const Color(0xFF05070C),
      body: SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF02040A),
                    const Color(0xFF0A111C),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: -30,
            bottom: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF3A72FF).withOpacity(0.25),
              ),
            ),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0.06,
              child: Center(
                child: Text(
                  '(x2 + y2) = c2\n d = R * c\n atan2(a, b)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _tag('Athletics Mode Active', accent, Icons.directions_run),
                      _tag('UNIDEL SMART SPORTS TRACKING', const Color(0xFF0BD39C), Icons.shield),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 930;
                      return compact
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _heroBlock(sport),
                                const SizedBox(height: 12),
                                _readinessCard(accent),
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: _heroBlock(sport)),
                                const SizedBox(width: 16),
                                Expanded(flex: 2, child: _readinessCard(accent)),
                              ],
                            );
                    },
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: accent, width: 1.6),
                      color: Colors.black.withOpacity(0.45),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withOpacity(0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: LinearGradient(
                              colors: [accent.withOpacity(0.45), const Color(0xFF1A2535)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Icon(sport['icon'] as IconData, color: Colors.white, size: 34),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${sport['emoji']} ${sport['name']}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                sport['description'] as String,
                                style: TextStyle(color: Colors.white.withOpacity(0.86), fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.fitness_center, color: Colors.white.withOpacity(0.7), size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _selectedIndex > 0
                            ? () => setState(() => _selectedIndex--)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        color: Colors.white,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(sports.length, (i) {
                              final selected = _selectedIndex == i;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(
                                    sports[i]['name'] as String,
                                    style: TextStyle(
                                      color: selected ? Colors.black : Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  selected: selected,
                                  selectedColor: sports[i]['accent'] as Color,
                                  backgroundColor: const Color(0xFF0B0F18),
                                  onSelected: (_) => setState(() => _selectedIndex = i),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _selectedIndex < sports.length - 1
                            ? () => setState(() => _selectedIndex++)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        color: Colors.white,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _featureChip('Live GPS', Icons.gps_fixed, const Color(0xFF00F5B0)),
                      _featureChip('Offline Sync', Icons.sync, const Color(0xFF66C2FF)),
                      _featureChip('Safety Alerts', Icons.security, const Color(0xFFFFC107)),
                      _featureChip('Performance Log', Icons.show_chart, const Color(0xFF39E5A8)),
                    ],
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => IdentitySelectionScreen(
                              selectedSport: sport['name'] as String,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFBDF231),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'START TRACKING',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Mobile-ready campus sports tracking with real-time metrics and offline data safety.',
                    style: TextStyle(color: Colors.white.withOpacity(0.72), fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _heroBlock(Map<String, dynamic> sport) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Track Every Athlete.\nProtect Every Session.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 46,
            fontWeight: FontWeight.w800,
            height: 1.02,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${sport['name']} reel playing: ${sport['description']}',
          style: TextStyle(color: Colors.white.withOpacity(0.86), fontSize: 20),
        ),
      ],
    );
  }

  Widget _readinessCard(Color accent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
        color: Colors.black.withOpacity(0.35),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Live Session Readiness',
                  style: TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w700),
                ),
              ),
              CircleAvatar(
                radius: 12,
                backgroundColor: accent,
                child: const Icon(Icons.pause, size: 15, color: Colors.black),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _lineBullet('Sport mode: ${sports[_selectedIndex]['name']}', accent),
          _lineBullet('Tracking interval: 5 sec updates', const Color(0xFF66C2FF)),
          _lineBullet('Health monitoring: Active threshold alerts', const Color(0xFFFFC107)),
          _lineBullet('Sync mode: Online + Offline cache', const Color(0xFF39E5A8)),
        ],
      ),
    );
  }

  Widget _lineBullet(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color),
        color: Colors.black.withOpacity(0.35),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
        color: Colors.black.withOpacity(0.35),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

// Identity Selection Screen
class IdentitySelectionScreen extends StatefulWidget {
  final String selectedSport;
  
  const IdentitySelectionScreen({
    required this.selectedSport,
    Key? key,
  }) : super(key: key);

  @override
  State<IdentitySelectionScreen> createState() => _IdentitySelectionScreenState();
}

class _IdentitySelectionScreenState extends State<IdentitySelectionScreen> {
  final TextEditingController _userIdController = TextEditingController();
  final TextEditingController _deviceIdController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _userIdController.text = 'user_001';
    _deviceIdController.text = 'device_android_001';
  }

  @override
  void dispose() {
    _userIdController.dispose();
    _deviceIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SolarizedDark.bgPrimary,
      appBar: AppBar(
        title: Text('Sport: ${widget.selectedSport}'),
        backgroundColor: SolarizedDark.base02,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 32),
                
                Text(
                  'Enter Your Details',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: SolarizedDark.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                SizedBox(height: 32),
                
                TextField(
                  controller: _userIdController,
                  style: TextStyle(color: SolarizedDark.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'User ID',
                    labelStyle: TextStyle(color: SolarizedDark.textSecondary),
                    prefixIcon: Icon(Icons.person, color: SolarizedDark.cyan),
                  ),
                ),
                
                SizedBox(height: 20),
                
                TextField(
                  controller: _deviceIdController,
                  style: TextStyle(color: SolarizedDark.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Device ID',
                    labelStyle: TextStyle(color: SolarizedDark.textSecondary),
                    prefixIcon: Icon(Icons.phone_iphone, color: SolarizedDark.cyan),
                  ),
                ),
                
                SizedBox(height: 48),
                
                ElevatedButton(
                  onPressed: () {
                    final userId = _userIdController.text.trim();
                    final deviceId = _deviceIdController.text.trim();
                    
                    if (userId.isEmpty || deviceId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Please fill in all fields')),
                      );
                      return;
                    }
                    
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DashboardScreen(
                          userId: userId,
                          deviceId: deviceId,
                        ),
                      ),
                    );
                  },
                  child: Text('START TRACKING'),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
