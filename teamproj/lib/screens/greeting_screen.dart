import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' as Math;
import 'dart:ui';

class GreetingScreen extends StatefulWidget {
  const GreetingScreen({Key? key}) : super(key: key);

  @override
  _GreetingScreenState createState() => _GreetingScreenState();
}

class _GreetingScreenState extends State<GreetingScreen>
    with TickerProviderStateMixin {
  String greeting = '';
  String userName = 'User'; // Default fallback name
  String avatarPath = 'assets/avatars/fox.png'; // Default avatar path

  late AnimationController _sunController;
  late Animation<double> _sunAnimation;
  late AnimationController _waveController;
  AnimationController? _cloudController;
  bool _showMoon = false;

  @override
  void initState() {
    super.initState();
    _setGreeting();
    _fetchAvatar();
    _navigateToHome();

    // Sunrise animation controller for morning
    _sunController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _sunAnimation = Tween<double>(begin: 500, end: 100).animate(
      CurvedAnimation(parent: _sunController, curve: Curves.easeInOut),
    );

    // Wave animation controller for evening
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // Cloud animation controller for afternoon
    if (greeting == 'Good Afternoon') {
      _cloudController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 10),
      )..repeat();
    }

    // Start animations based on greeting
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (greeting == 'Good Morning') {
        _sunController.forward();
      } else if (greeting == 'Good Evening') {
        setState(() => _showMoon = true);
      }
    });
  }

  Future<void> _fetchAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('selected_avatar');
    if (stored != null) {
      setState(() {
        avatarPath = stored;
      });
    }
  }

  Future<void> _setGreeting() async {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }

    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data() as Map<String, dynamic>;
          setState(() {
            userName = data['name'] ?? 'User';
          });
        }
      } catch (e) {
        print('Error fetching user data: $e');
      }
    }

    setState(() {});
  }

  void _navigateToHome() {
    Timer(const Duration(seconds: 4), () {
      Navigator.of(context).pushReplacementNamed('/home');
    });
  }

  @override
  void dispose() {
    _sunController.dispose();
    _waveController.dispose();
    _cloudController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(seconds: 2),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _getBackgroundColors(),
          ),
        ),
        child: Stack(
          children: [
            if (greeting == 'Good Morning')
              AnimatedBuilder(
                animation: _sunController,
                builder: (context, child) {
                  return Positioned(
                    top: _sunAnimation.value,
                    left: MediaQuery.of(context).size.width / 2 - 50,
                    child: child!,
                  );
                },
                child: _buildSun(),
              ),
            if (greeting == 'Good Evening') ...[
              Positioned.fill(
                child: CustomPaint(
                  painter: StarPainter(),
                ),
              ),
              Positioned(
                top: 100,
                left: MediaQuery.of(context).size.width - 150,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey.shade300,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (greeting == 'Good Afternoon' && _cloudController != null)
              _buildClouds(),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$greeting, $userName!',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 1000),
                    tween: Tween(begin: 0.0, end: 1.0),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: child,
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: greeting == 'Good Morning'
                            ? [
                                BoxShadow(
                                  color: Colors.yellow.shade200,
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                )
                              ]
                            : [],
                      ),
                      child: CircleAvatar(
                        backgroundImage: AssetImage(avatarPath),
                        radius: 50,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Color> _getBackgroundColors() {
    if (greeting == 'Good Morning') {
      return [Colors.deepOrange.shade700, Colors.blue.shade300];
    } else if (greeting == 'Good Afternoon') {
      return [Colors.blue.shade400, Colors.blue.shade700];
    } else {
      return [
        const Color.fromARGB(255, 57, 4, 92), // Deep purple night sky
        Color.fromARGB(25, 1, 10, 92), // deep space blue (bottom of wave)
      ];
    }
  }

  Widget _buildSun() {
    return Container(
      width: 100,
      height: 100,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.yellow,
        boxShadow: [
          BoxShadow(
            color: Colors.yellowAccent,
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
    );
  }

  Widget _buildClouds() {
    return AnimatedBuilder(
      animation: _cloudController!,
      builder: (context, child) {
        double screenWidth = MediaQuery.of(context).size.width;
        double cloudPosition =
            _cloudController!.value * (screenWidth + 200) - 200;
        return Stack(
          children: [
            Positioned(top: 50, left: cloudPosition, child: _buildCloud()),
            Positioned(
                top: 120,
                left:
                    (cloudPosition + screenWidth * 0.5) % (screenWidth + 200) -
                        200,
                child: _buildCloud()),
            Positioned(
                top: 80,
                left:
                    (cloudPosition + screenWidth * 0.8) % (screenWidth + 200) -
                        200,
                child: _buildCloud()),
          ],
        );
      },
    );
  }

  Widget _buildCloud() {
    return Icon(
      Icons.cloud,
      size: 80,
      color: Colors.white.withOpacity(0.8),
    );
  }

  Widget _buildMoonAndStars() {
    return Stack(
      children: [
        Positioned(
          top: 100,
          left: MediaQuery.of(context).size.width - 150,
          child: _buildMoon(),
        ),
      ],
    );
  }

  Widget _buildMoon() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.grey.shade300,
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.5),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
    );
  }

  Widget _buildWaves() {
    return Positioned(
      bottom: -20,
      left: 0,
      right: 0,
      child: AnimatedBuilder(
        animation: _waveController,
        builder: (context, child) {
          return ClipPath(
            clipper: WaveClipper(_waveController.value, waveOffset: 0),
            child: Container(
              height: 200,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.fromARGB(
                        155, 2, 32, 94), // dark steel blue (top of wave)
                    Color.fromARGB(
                        120, 1, 10, 92), // deep space blue (bottom of wave)
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class WaveClipper extends CustomClipper<Path> {
  final double animationValue;
  final double waveOffset;

  WaveClipper(this.animationValue, {this.waveOffset = 0.0});

  @override
  Path getClip(Size size) {
    final path = Path();
    final double waveHeight = 20;
    final double speed = (animationValue + waveOffset) * 2 * Math.pi;

    path.lineTo(0, size.height);

    for (double i = 0; i <= size.width; i++) {
      double y = waveHeight *
          (0.5 + 0.5 * Math.sin((i / size.width * 2 * Math.pi) + speed));
      path.lineTo(i, size.height - y);
    }

    path.lineTo(size.width, size.height);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => true;
}

class StarPainter extends CustomPainter {
  final int starCount;
  final List<Offset> stars;
  final Math.Random random = Math.Random();

  StarPainter({this.starCount = 100})
      : stars = List.generate(
          100,
          (_) => Offset(
            Math.Random().nextDouble() * 400, // X position (will scale later)
            Math.Random().nextDouble() * 600, // Y position
          ),
        );

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.5;

    for (var star in stars) {
      final dx = star.dx / 400 * size.width;
      final dy = star.dy / 600 * size.height; // top 70% only
      canvas.drawPoints(PointMode.points, [Offset(dx, dy)], paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
