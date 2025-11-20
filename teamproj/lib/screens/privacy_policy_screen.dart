import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context); // Get the current theme

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: theme.appBarTheme.backgroundColor, // Dynamic AppBar color
        iconTheme: IconThemeData(color: theme.iconTheme.color), // Dynamic icon color
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privacy Policy',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                'Effective Date: September 1st, 2024.\n\n'
                'Welcome to ClearTask! Your privacy is important to us. '
                'This Privacy Policy outlines how we collect, use, and protect your personal information.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),

              _buildSectionHeader(theme, '1. Information We Collect'),
              _buildSectionBody(
                theme,
                '- **Personal Information**: Name, email address, phone number, etc.\n'
                '- **Usage Data**: Information on how you interact with our app.\n'
                '- **Device Information**: Device model, OS version, and other related details.',
              ),

              _buildSectionHeader(theme, '2. How We Use Your Information'),
              _buildSectionBody(
                theme,
                '- Improving app performance and user experience.\n'
                '- Providing customer support.\n'
                '- Sending important updates and notifications.',
              ),

              _buildSectionHeader(theme, '3. Data Sharing & Security'),
              _buildSectionBody(
                theme,
                '- We **do not** sell or share your personal information with third parties.\n'
                '- We use encryption and secure storage to protect your data.\n'
                '- Your information is only accessible to authorized personnel.',
              ),

              _buildSectionHeader(theme, '4. Cookies & Tracking Technologies'),
              _buildSectionBody(
                theme,
                'We may use cookies and analytics tools to improve app performance and track usage trends. '
                'You can disable cookies in your device settings if you prefer.',
              ),

              _buildSectionHeader(theme, '5. Your Rights & Choices'),
              _buildSectionBody(
                theme,
                '- You can request access to your data.\n'
                '- You have the right to delete or modify your personal information.\n'
                '- You can opt out of marketing emails at any time.',
              ),

              _buildSectionHeader(theme, '6. Updates to This Privacy Policy'),
              _buildSectionBody(
                theme,
                'We may update this Privacy Policy periodically. We encourage you to review this page regularly for any changes.',
              ),

              _buildSectionHeader(theme, '7. Contact Us'),
              _buildSectionBody(
                theme,
                'If you have any questions about this Privacy Policy, you can contact us at: [Your Contact Email]',
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildSectionBody(ThemeData theme, String content) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        content,
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}
