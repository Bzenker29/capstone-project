import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({Key? key}) : super(key: key);

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  int streak = 0;
  int taskCount = 0;
  int projectCount = 0;
  int eventCount = 0;
  String userName = 'User';

  @override
  void initState() {
    super.initState();
    _fetchUserStats();
  }

Future<void> _fetchUserStats() async {
  final userId = FirebaseAuth.instance.currentUser?.uid;
  if (userId == null) return;

  try {
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);

    // Get streak
    final streakDoc = await userRef.collection('streaks').doc('streakData').get();
    if (streakDoc.exists) {
      streak = streakDoc['streak'] ?? 0;
    }

    // Get user name
    final userDoc = await userRef.get();
      if (userDoc.exists) {
        if (userDoc.exists) {
        final data = userDoc.data()!;
        userName = data['name'] ?? 'User';

        taskCount = data['totalCompletedTasks'] ?? 0;
        projectCount = data['totalProjectsCreated'] ?? 0;
        eventCount = data['totalEventsLogged'] ?? 0;

        setState(() {});
      }
    }
  } catch (e) {
    print('Error fetching user stats: $e');
  }
}


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF2F2F2),
      appBar: AppBar(
        title: const Text('Your Progress',
        style: TextStyle(fontWeight: FontWeight.bold)
        ),
        centerTitle: true,
        backgroundColor: Colors.blue,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Hi, $userName!',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textColor)),
              const SizedBox(height: 20),
              _buildStatCard('🔥 Current Streak', '$streak days', Colors.black),
              const SizedBox(height: 20),
              _buildStatCard('✅ Tasks Completed', '$taskCount tasks', Colors.black),
              const SizedBox(height: 20),
              _buildStatCard('📁 Projects Created', '$projectCount projects', Colors.black),
              const SizedBox(height: 20),
              _buildStatCard('📅 Events Logged', '$eventCount events', Colors.black),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(title,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: color)),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

