import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:teamproj/services/event_management.dart';
import 'package:teamproj/services/task_service.dart';
import 'package:teamproj/services/preferences_helper.dart';
import '/services/auth_service.dart';
import 'opening_screen.dart';
import 'privacy_policy_screen.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../widgets/themes.dart';
import '/services/permission_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teamproj/services/project_service.dart';

const String defaultImageUrl =
    'https://external-content.duckduckgo.com/iu/?u=https%3A%2F%2Ftse4.mm.bing.net%2Fth%3Fid%3DOIP.Y0wVP5QF-JzPtas49on1HAHaHa%26pid%3DApi&f=1&ipt=24928c5e90cf8168a50bd70b89ff1cbacf104f24b78cef91b37ca2ba4005c9&ipo=images';

class SettingsScreen extends StatefulWidget {
  final EventsRepository eventsRepository;
  final TasksRepository tasksRepository;
  final ProjectRepository projectRepository;

  const SettingsScreen({
    super.key,
    required this.eventsRepository,
    required this.tasksRepository,
    required this.projectRepository,
  });

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkModeEnabled = false;
  @override
  void initState() {
    super.initState();
    _loadBackgroundPreferences();
  }

  Future<void> _toggleDarkMode(bool value) async {
    setState(() {
      _darkModeEnabled = value;
    });
    await PreferencesHelper.setDarkModeEnabled(value);
  }

  Future<void> _loadBackgroundPreferences() async {
    bool isDarkEnabled = await PreferencesHelper.areDarkModeEnabled();
    setState(() {
      _darkModeEnabled = isDarkEnabled;
    });
  }

  Future<Map<String, dynamic>> _getUserData() async {
    final String? userId = AuthService().getCurrentUserId();
    if (userId == null)
      return {"name": "User", "email": "", "profileImageUrl": defaultImageUrl};
    final DocumentSnapshot doc =
        await FirebaseFirestore.instance.collection('users').doc(userId).get();
    if (doc.exists && doc.data() != null) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        "name": data['name'] ?? "User",
        "email": data['email'] ?? "",
        "profileImageUrl": data['profileImageUrl'] ?? defaultImageUrl,
      };
    }
    return {"name": "User", "email": "", "profileImageUrl": defaultImageUrl};
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return Scaffold(
      backgroundColor: theme.brightness == Brightness.dark
          ? Colors.black
          : const Color(0xFFF2F2F2),
      appBar: AppBar(
        title: Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
        ),
        centerTitle: true,
        backgroundColor: theme.brightness == Brightness.dark
            ? Colors.lightBlue
            : Colors.blue,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _getUserData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data ??
              {"name": "User", "email": "", "profileImageUrl": defaultImageUrl};

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 20),
              Center(
                child: FutureBuilder<String>(
                  future: _getSelectedAvatarPath(),
                  builder: (context, avatarSnapshot) {
                    final avatarPath =
                        avatarSnapshot.data ?? 'assets/avatars/fox.png';

                    return Column(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.grey[300],
                          backgroundImage: AssetImage(avatarPath),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          data['name'],
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            String currentAvatar =
                                prefs.getString('selected_avatar') ??
                                    'assets/avatars/fox.png';
                            TextEditingController nameController =
                                TextEditingController(text: data['name']);
                            TextEditingController emailController =
                                TextEditingController(text: data['email']);

                            await showDialog(
                              context: context,
                              builder: (context) {
                                String selectedAvatar = currentAvatar;

                                return StatefulBuilder(
                                  builder: (context, setState) => AlertDialog(
                                    title: Text(
                                      'Edit Profile',
                                      style: TextStyle(
                                        color: Theme.of(context).brightness == Brightness.dark
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                    ),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextField(
                                          controller: nameController,
                                          decoration: const InputDecoration(hintText: "Enter your name"),
                                        ),
                                        const SizedBox(height: 16),
                                        TextField(
                                          controller: emailController,
                                          decoration: const InputDecoration(hintText: "Enter email"),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          "Choose Avatar:",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).brightness == Brightness.dark
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: [
                                            'assets/avatars/fox.png',
                                            'assets/avatars/cat.png',
                                            'assets/avatars/frog.png',
                                            'assets/avatars/owl.png',
                                          ].map((path) {
                                            bool isSelected = selectedAvatar == path;
                                            return GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  selectedAvatar = path;
                                                });
                                              },
                                              child: Container(
                                                width: 70,
                                                height: 70,
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                    color: isSelected ? Colors.blue : Colors.transparent,
                                                    width: 3,
                                                  ),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                padding: const EdgeInsets.all(4),
                                                child: Image.asset(path),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(context).pop(),
                                        child: Text(
                                          'Cancel',
                                          style: TextStyle(
                                            color: Theme.of(context).brightness == Brightness.dark
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () async {
                                          final userId = AuthService().getCurrentUserId();
                                          final currentUser = FirebaseAuth.instance.currentUser;

                                          try {
                                            if (userId != null && currentUser != null) {
                                              final newEmail = emailController.text.trim();
                                              final currentEmail = currentUser.email ?? '';
                                              final nameChanged = nameController.text.isNotEmpty;
                                              final emailChanged = newEmail.isNotEmpty && newEmail != currentEmail;

                                              // If the email has changed, send verification link
                                              if (emailChanged) {
                                                await currentUser.verifyBeforeUpdateEmail(newEmail);

                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'A verification link has been sent to $newEmail.\nPlease check your email to confirm the change. Then sign out and log back in to finalize changes',
                                                    ),
                                                    duration: const Duration(seconds: 6),
                                                    behavior: SnackBarBehavior.floating,
                                                  ),
                                                );
                                              }

                                              // Reload user to get latest info
                                              await currentUser.reload();
                                              final refreshedUser = FirebaseAuth.instance.currentUser;
                                              final updatedEmail = refreshedUser?.email ?? currentEmail;

                                              // Update Firestore user document
                                              await FirebaseFirestore.instance.collection('users').doc(userId).update({
                                                'name': nameController.text,
                                                'email': updatedEmail,
                                              });

                                              // Update local prefs
                                              await prefs.setString('user_email', updatedEmail);
                                              await prefs.setString('selected_avatar', selectedAvatar);

                                              if (!emailChanged) {
                                                // Only show profile updated if email wasn’t changed
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('Profile updated successfully.')),
                                                );
                                              }
                                            }
                                          } on FirebaseAuthException catch (e) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Error: ${e.message}')),
                                            );
                                          }

                                          Navigator.of(context).pop(); // Close the dialog after saving
                                        },

                                        child: Text(
                                          'Save',
                                          style: TextStyle(
                                            color: Theme.of(context).brightness == Brightness.dark
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                );
                              },
                            );

                            setState(() {}); // Refresh avatar and name
                          },
                          child: Text(
                            "Edit Profile",
                            style: TextStyle(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white
                                  : Colors.black,
                            ),
                          ),

                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              _buildSettingOption(
                title: 'Background Mode',
                value: _darkModeEnabled,
                onChanged: (bool newValue) {
                  themeNotifier.toggleTheme();
                  _toggleDarkMode(newValue);
                },
                theme: theme,
              ),
              const SizedBox(height: 20),
              const SizedBox(height: 20),
              _buildSettingOptionButton(
                title: 'Delete Notifications',
                buttonText: 'Delete All',
                onPressed: () async {
                  await widget.tasksRepository.notiEmpty();
                  await widget.eventsRepository.notiEmpty();
                },
                theme: theme,
              ),
              const SizedBox(height: 20),
              _buildSettingOptionButton(
                title: 'Delete All Tasks & Projects',
                buttonText: 'Delete',
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) {
                      final isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      final cancelColor = isDark ? Colors.white : Colors.black;
                      final deleteColor = isDark ? Colors.red[300] : Colors.red;

                      return AlertDialog(
                        backgroundColor:
                            isDark ? Colors.grey[900] : Colors.white,
                        title: Text(
                          'Confirm Deletion',
                          style: TextStyle(color: cancelColor),
                        ),
                        content: Text(
                          'Are you sure you want to delete all tasks and projects? This cannot be undone.',
                          style: TextStyle(color: cancelColor),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            style: TextButton.styleFrom(
                                foregroundColor: cancelColor),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            style: TextButton.styleFrom(
                                foregroundColor: deleteColor),
                            child: const Text('Delete'),
                          ),
                        ],
                      );
                    },
                  );

                  if (confirm == true) {
                    // Show loading spinner while deleting
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) =>
                          const Center(child: CircularProgressIndicator()),
                    );

                    await widget.tasksRepository.deleteAllTasks();
                    await widget.projectRepository.deleteAllProjects();

                    // Close loading spinner
                    Navigator.of(context).pop();

                    // Show confirmation message
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('All tasks deleted.')),
                    );
                  }
                },
                theme: theme,
              ),
              const SizedBox(height: 20),
              _buildSettingOptionButton(
                title: 'Notification Settings',
                buttonText: 'Settings',
                onPressed: () async {
                  await PermissionService.openSettings();
                },
                theme: theme,
              ),
              const SizedBox(height: 20),
              _buildSettingOptionButton(
                title: 'Privacy Policy',
                buttonText: 'View Policy',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const PrivacyPolicyScreen()),
                  );
                },
                theme: theme,
              ),
              const SizedBox(height: 20),
              Center(
                child: ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? Colors.lightBlue
        : Colors.blue,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    ),
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 40),
  ),
  onPressed: () async {
    await AuthService().signout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => OpeningScreen()),
      (route) => false,
    );
  },
  child: Text(
    "Sign Out",
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
    ),
  ),
),

              ),
            ],
          );
        },
      ),
      bottomNavigationBar: CustomBottomNavigationBar(currentIndex: 0),
    );
  }

  Widget _buildSettingOption({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required ThemeData theme,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: theme.colorScheme.secondary,
        ),
      ],
    );
  }

  Widget _buildSettingOptionButton({
    required String title,
    required String buttonText,
    required VoidCallback onPressed,
    required ThemeData theme,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
        ),
        ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.brightness == Brightness.dark
                ? Colors.lightBlue
                : Colors.blue,
            foregroundColor: theme.brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
            minimumSize: const Size(80, 40),
          ),
          child: Text(buttonText),
        ),
      ],
    );
  }

  Future<String> _getSelectedAvatarPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selected_avatar') ?? 'assets/avatars/fox.png';
  }
}
