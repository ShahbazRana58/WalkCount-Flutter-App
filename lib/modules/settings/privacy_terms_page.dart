import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/onbaord_bg.dart';

class PrivacyTermsPage extends StatelessWidget {
  const PrivacyTermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const OnbaordBg(path: 'assets/images/analytics-bg.png'),
        Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textMain, size: 18),
                ),
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: MediaQuery.of(context).padding.top + 50,
                bottom: 30,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 30),
                  _buildSection('Privacy Policy', [
                    _buildPolicyItem('Information We Collect', [
                      '• Account information (email, name)',
                      '• Health and fitness data (steps, distance, goals)',
                      '• Device information and usage statistics',
                      '• Location data (only when explicitly enabled)',
                    ]),
                    _buildPolicyItem('How We Use Your Information', [
                      '• To provide and maintain our walking tracker service',
                      '• To track your daily steps and fitness goals',
                      '• To personalize your experience',
                      '• To improve our app functionality',
                    ]),
                    _buildPolicyItem('Data Protection', [
                      '• All data is encrypted in transit and at rest',
                      '• We use industry-standard security measures',
                      '• Your health data is stored securely',
                      '• We never sell your personal information',
                    ]),
                    _buildPolicyItem('Your Rights', [
                      '• Access your personal data anytime',
                      '• Request deletion of your account and data',
                      '• Export your data in portable format',
                      '• Opt-out of data collection where possible',
                    ]),
                  ]),
                  const SizedBox(height: 30),
                  _buildSection('Terms of Service', [
                    _buildPolicyItem('Service Agreement', [
                      '• This app is provided "as is" for personal use',
                      '• You must be at least 13 years old to use this service',
                      '• You are responsible for maintaining account security',
                      '• We may update these terms periodically',
                    ]),
                    _buildPolicyItem('Acceptable Use', [
                      '• Use the app for legitimate fitness tracking purposes',
                      '• Do not attempt to manipulate step counts or data',
                      '• Respect other users\' privacy and data',
                      '• Do not reverse engineer or copy our app',
                    ]),
                    _buildPolicyItem('Health Data Disclaimer', [
                      '• This app is not a medical device',
                      '• Consult healthcare professionals for medical advice',
                      '• Step counts are estimates and may not be 100% accurate',
                      '• Use this app as part of a broader health strategy',
                    ]),
                    _buildPolicyItem('Limitation of Liability', [
                      '• We are not liable for injuries during physical activity',
                      '• We do not guarantee uninterrupted service',
                      '• Data accuracy is not guaranteed for medical purposes',
                      '• Use at your own risk and discretion',
                    ]),
                  ]),
                  const SizedBox(height: 30),
                  _buildSection('Contact Information', [
                    _buildPolicyItem('Get in Touch', [
                      '• For privacy concerns: privacy@walkcount.app',
                      '• For technical support: support@walkcount.app',
                      '• For general inquiries: hello@walkcount.app',
                      '• Response time: Within 48 hours',
                    ]),
                    _buildPolicyItem('Data Requests', [
                      '• To request your data: data@walkcount.app',
                      '• To delete your account: delete@walkcount.app',
                      '• Include your registered email in all requests',
                      '• We verify all requests before processing',
                    ]),
                  ]),
                  const SizedBox(height: 30),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Privacy & Terms',
          style: const TextStyle(
            color: AppColors.textMain,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Last updated: ${DateTime.now().year}',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textMain,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),
        ...children,
      ],
    );
  }

  Widget _buildPolicyItem(String title, List<String> points) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textMain,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ...points.map((point) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              point,
              style: TextStyle(
                color: AppColors.textSecondary.withOpacity(0.8),
                fontSize: 14,
                height: 1.4,
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2D4A43).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFB4E6D8).withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            'Your Privacy Matters',
            style: const TextStyle(
              color: AppColors.textMain,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We are committed to protecting your personal information and being transparent about how we use it. If you have any questions about this Privacy Policy or our Terms of Service, please don\'t hesitate to contact us.',
            style: TextStyle(
              color: AppColors.textSecondary.withOpacity(0.8),
              fontSize: 14,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
