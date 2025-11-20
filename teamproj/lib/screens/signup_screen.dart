import 'package:teamproj/screens/home_screen.dart';
import '/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'login_screen.dart';

class SignupScreen extends StatelessWidget {
  SignupScreen({super.key});

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

@override
Widget build(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final backgroundColor = isDark ? Colors.black : Colors.white;
  final textColor = isDark ? Colors.white : Colors.black;

  return Scaffold(
    backgroundColor: backgroundColor,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 60,
      title: Text(
        "Register Account",
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 24,
        ),
      ),
      centerTitle: true,
      iconTheme: IconThemeData(color: textColor),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            _buildHeader(context),
            const SizedBox(height: 40),
            _nameInput(context),
            const SizedBox(height: 20),
            _emailInput(context),
            const SizedBox(height: 20),
            _passwordInput(context),
            const SizedBox(height: 40),
            _signupButton(context),
            const SizedBox(height: 20),
            _loginRedirect(context),
          ],
        ),
      ),
    ),
  );
}


Widget _buildHeader(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const Icon(Icons.person_add, size: 80, color: Colors.lightBlueAccent),
      const SizedBox(height: 10),
      Text(
        'Create your account',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w400,
          color: isDark ? Colors.grey[300] : Colors.grey[700],
        ),
      ),
    ],
  );
}


Widget _nameInput(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return TextField(
    controller: _nameController,
    keyboardType: TextInputType.name,
    style: TextStyle(color: isDark ? Colors.white : Colors.black),
    decoration: InputDecoration(
      labelText: 'Name',
      labelStyle: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey),
      hintText: 'Enter your name',
      hintStyle: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      filled: true,
      fillColor: isDark ? const Color(0xFF2C2C2C) : const Color(0xfff7f7f9),
    ),
  );
}


Widget _emailInput(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return TextField(
    controller: _emailController,
    keyboardType: TextInputType.emailAddress,
    style: TextStyle(color: isDark ? Colors.white : Colors.black),
    decoration: InputDecoration(
      labelText: 'Email Address',
      labelStyle: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey),
      hintText: 'Enter your email',
      hintStyle: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      filled: true,
      fillColor: isDark ? const Color(0xFF2C2C2C) : const Color(0xfff7f7f9),
    ),
  );
}


Widget _passwordInput(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return TextField(
    controller: _passwordController,
    obscureText: true,
    style: TextStyle(color: isDark ? Colors.white : Colors.black),
    decoration: InputDecoration(
      labelText: 'Password',
      labelStyle: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey),
      hintText: 'Enter your password',
      hintStyle: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      filled: true,
      fillColor: isDark ? const Color(0xFF2C2C2C) : const Color(0xfff7f7f9),
    ),
  );
}


  Widget _signupButton(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.lightBlueAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(vertical: 18),
      ),
      onPressed: () async {
        String name = _nameController.text.trim();
        String email = _emailController.text.trim();
        String password = _passwordController.text.trim();

        // Validate input fields
        if (name.isEmpty || email.isEmpty || password.isEmpty) {
          _showErrorDialog(context, "All fields are required.");
          return;
        }

        try {
          bool isSignedUp = await AuthService().signup(
            name: name,
            email: email,
            password: password,
          );

          if (isSignedUp) {
            print("Signup successful!");
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => HomeScreen()),
            );
          } else {
            _showErrorDialog(context, "Signup failed. Please try again.");
          }
        } catch (e) {
          print("Signup error: $e");
          _showErrorDialog(context, "An unexpected error occurred.");
        }
      },
      child: const Text(
        "Sign Up",
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

 Widget _loginRedirect(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final labelColor = isDark ? Colors.grey[300] : Colors.grey[800];
  final linkColor = isDark ? Colors.white : Colors.black;

  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        "Already have an account?",
        style: TextStyle(fontSize: 14, color: labelColor),
      ),
      TextButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => LoginScreen()),
          );
        },
        style: TextButton.styleFrom(
          foregroundColor: linkColor,
        ),
        child: const Text(
          "Log In",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ],
  );
}


  // Error Dialog
  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Signup Failed'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
