import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/constants/app_constants.dart';

final notificationSettingsProvider = StateNotifierProvider<NotificationSettingsNotifier, Map<String, bool>>((ref) {
  return NotificationSettingsNotifier();
});

class NotificationSettingsNotifier extends StateNotifier<Map<String, bool>> {
  final Dio _dio = Dio();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  NotificationSettingsNotifier()
      : super({
          'credit_expiry': true,
          'monthly_grant': true,
          'new_sets': true,
          'exam_countdown': true,
        }) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final token = await _storage.read(key: AppConstants.secureAccessTokenKey);
      if (token != null) {
        final res = await _dio.get('http://10.0.2.2:5000/auth/me', options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ));
        
        final settings = res.data['notification_settings'] as Map<String, dynamic>?;
        if (settings != null) {
          state = {
            'credit_expiry': settings['credit_expiry'] ?? true,
            'monthly_grant': settings['monthly_grant'] ?? true,
            'new_sets': settings['new_sets'] ?? true,
            'exam_countdown': settings['exam_countdown'] ?? true,
          };
        }
      }
    } catch (e) {
      // Degrades if network error
    }
  }

  Future<void> updateSetting(String key, bool val) async {
    final updated = Map<String, bool>.from(state);
    updated[key] = val;
    state = updated;

    try {
      final token = await _storage.read(key: AppConstants.secureAccessTokenKey);
      if (token != null) {
        // Send state updates to user endpoint
        await _dio.post('http://10.0.2.2:5000/auth/update-settings', data: {
          'notification_settings': updated,
        }, options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ));
      }
    } catch (e) {
      // Degrades
    }
  }
}

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);
    final notifier = ref.read(notificationSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Preferences'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Manage Alert Channels',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
            ),
            const SizedBox(height: 8),
            Text(
              'Select which push channels you wish to receive from Entrance Nepal mentors.',
              style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 24),
            
            _buildToggleRow(
              context,
              'Credit Expiry Warnings',
              'Receive alerts 3 days before your purchased credits are set to expire.',
              settings['credit_expiry'] ?? true,
              (val) => notifier.updateSetting('credit_expiry', val),
            ),
            const Divider(height: 32),

            _buildToggleRow(
              context,
              'Monthly Free Grants',
              'Alert me when my 1 free IOE and KU test credits are added on the 1st.',
              settings['monthly_grant'] ?? true,
              (val) => notifier.updateSetting('monthly_grant', val),
            ),
            const Divider(height: 32),

            _buildToggleRow(
              context,
              'New Mock Sets Published',
              'Instant alert when academic advisors publish a new exam practice paper.',
              settings['new_sets'] ?? true,
              (val) => notifier.updateSetting('new_sets', val),
            ),
            const Divider(height: 32),

            _buildToggleRow(
              context,
              'Exam Date Countdowns',
              'Get weekly and final 7-day revision alerts for your targeted boards.',
              settings['exam_countdown'] ?? true,
              (val) => notifier.updateSetting('exam_countdown', val),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleRow(
    BuildContext context,
    String title,
    String description,
    bool val,
    ValueChanged<bool> onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppConstants.navyColor),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(fontSize: 12, color: Colors.grey[600], height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Switch.adaptive(
          value: val,
          activeColor: AppConstants.primaryColor,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
