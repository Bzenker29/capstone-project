import '/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Added import for User class
import 'signup_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatelessWidget {
  LoginScreen({super.key});

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? Colors.black
        : Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 60,
      title: Text(
        "Login",
        style: TextStyle(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black,
          fontWeight: FontWeight.bold,
          fontSize: 24,
        ),
      ),
      centerTitle: true,
      iconTheme: IconThemeData(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black,
      ),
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
            _emailInput(context),
            const SizedBox(height: 20),
            _passwordInput(context),
            const SizedBox(height: 40),
            _loginButton(context),
            const SizedBox(height: 20),
            _signupRedirect(context),
            const SizedBox(height: 10),
            _forgotPassword(context),

          ],
        ),
      ),
    ),
  );
}


void _showErrorDialog(BuildContext context, String message) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Login Failed'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: Text('OK'),
        ),
      ],
    ),
  );
}


Widget _buildHeader(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const Icon(Icons.lock_outline, size: 80, color: Colors.lightBlueAccent),
      const SizedBox(height: 10),
      Text(
        'Welcome Back!',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w400,
          color: isDark ? Colors.grey[300] : Colors.grey[700],
        ),
      ),
    ],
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


  Widget _loginButton(BuildContext context) {
  return ElevatedButton(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.lightBlueAccent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(vertical: 18),
    ),
    onPressed: () async {
      String email = _emailController.text.trim();
      String password = _passwordController.text.trim();

      if (email.isEmpty || password.isEmpty) {
        // Show error message if fields are empty
        _showErrorDialog(context, "Please enter both email and password.");
        return;
      }

      try {
        // Call AuthService to sign in the user
        bool isLoggedIn = await AuthService().signin(
          email: email,
          password: password,
        );

        if (isLoggedIn) {
          print("Login successful!");
          // Navigate to HomeScreen on successful login
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => HomeScreen()),
          );
        } else {
          // Show error dialog if login fails
          _showErrorDialog(context, "Invalid email or password.");
        }
      } catch (e) {
        // Handle unexpected errors
        print("Login error: $e");
        _showErrorDialog(context, "An unexpected error occurred.");
      }
    },
    child: const Text(
      "Log In",
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    ),
  );
}


Widget _signupRedirect(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final labelColor = isDark ? Colors.grey[300] : Colors.grey[800];
  final linkColor = isDark ? Colors.white : Colors.black;

  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        "Don't have an account?",
        style: TextStyle(fontSize: 14, color: labelColor),
      ),
      TextButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => SignupScreen()),
          );
        },
        style: TextButton.styleFrom(
          foregroundColor: linkColor,
        ),
        child: const Text(
          "Sign Up",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ],
  );
}

  // forgot password button
  Widget _forgotPassword(BuildContext context) {
    // theme based styling
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? Colors.grey[300] : Colors.grey[800];
    final linkColor = isDark ? Colors.white : Colors.black;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Forgot your password?",
          style: TextStyle(fontSize: 14, color: labelColor),
        ),
        TextButton(
          onPressed: () {
            // reset dialog
            _passwordResetDialog(context);
          },
          style: TextButton.styleFrom(
            foregroundColor: linkColor,
          ),
          child: const Text(
            "Reset",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // password reset dialog
  void _passwordResetDialog(BuildContext context) {
    // controller for entering email
    final TextEditingController _resetEmailController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Password'),
        content: TextField(
          controller: _resetEmailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'Enter your email'),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              // user enters email
              String email = _resetEmailController.text.trim();
              if (email.isEmpty) {
                _showErrorDialog(context, "Please enter your email.");
                return;
              }
              try {
                // firebase reset logic
                await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password reset email sent!')),
                );
              } catch (e) {
                // handle error
                _showErrorDialog(context, "Failed to send reset email.");
              }
            },
            child: const Text('Send Reset Link'),
          ),
        ],
      ),
    );
  }

}