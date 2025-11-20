import 'package:cloud_firestore/cloud_firestore.dart';

class StreakService {
  final String userId; // Assuming you have a user ID from Firebase Auth

  StreakService({required this.userId});

  // user streaks collection as a sub collection of users
  final CollectionReference _userStreaks =
      FirebaseFirestore.instance.collection('users');

  Future<int> updateStreak() async {
    final DocumentReference userStreakDoc =
        _userStreaks.doc(userId).collection('streaks').doc('streakData');
    final DateTime today = DateTime.now();

    try {
      final DocumentSnapshot snapshot = await userStreakDoc.get();

      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>;
        final DateTime lastLogin = (data['lastLogin'] as Timestamp).toDate();
        int streak = data['streak'] ?? 0;

        if (_isNextDay(lastLogin, today)) {
          // Increment streak
          streak += 1;
        } else if (!_isSameDay(lastLogin, today)) {
          // Reset streak if not logged in consecutively
          streak = 1;
        }

        // Update Firestore
        await userStreakDoc.set({
          'lastLogin': today,
          'streak': streak,
        }, SetOptions(merge: true));

        return streak;
      } else {
        // New user or no streak data
        await userStreakDoc.set({
          'lastLogin': today,
          'streak': 1,
        });
        return 1;
      }
    } catch (e) {
      print('Error updating streak: $e');
      return 0;
    }
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  }

  bool _isNextDay(DateTime lastLogin, DateTime currentDate) {
    final DateTime nextDay = lastLogin.add(const Duration(days: 1));
    return _isSameDay(nextDay, currentDate);
  }
}
