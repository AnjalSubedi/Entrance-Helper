import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/verify_otp_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/exam/screens/exam_list_screen.dart';
import '../../features/exam/screens/exam_detail_screen.dart';
import '../../features/exam/screens/active_exam_screen.dart';
import '../../features/exam/screens/results_screen.dart';
import '../../features/wallet/screens/wallet_screen.dart';
import '../../features/wallet/screens/buy_tests_screen.dart';
import '../../features/analytics/screens/analytics_screen.dart';
import '../../features/leaderboard/screens/leaderboard_screen.dart';
import '../../features/resources/screens/resources_screen.dart';
import '../../features/resources/screens/resource_detail_screen.dart';
import '../../features/resources/screens/past_papers_screen.dart';
import '../../features/exam/models/test_model.dart';
import '../../features/resources/models/resource_model.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/verify-otp',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final email = extra?['email'] as String? ?? '';
          final purpose = extra?['purpose'] as String? ?? 'REGISTER';
          return VerifyOtpScreen(email: email, purpose: purpose);
        },
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) {
          final resetToken = state.uri.queryParameters['token'] ?? '';
          return ResetPasswordScreen(resetToken: resetToken);
        },
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const DummyHomeScreen(),
      ),
      GoRoute(
        path: '/tests',
        builder: (context, state) => const ExamListScreen(),
      ),
      GoRoute(
        path: '/exam-detail',
        builder: (context, state) {
          final test = state.extra as TestModel;
          return ExamDetailScreen(test: test);
        },
      ),
      GoRoute(
        path: '/exam/active',
        builder: (context, state) => const ActiveExamScreen(),
      ),
      GoRoute(
        path: '/exam/results/:sessionId',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId'] ?? '';
          return ResultsScreen(sessionId: sessionId);
        },
      ),
      GoRoute(
        path: '/wallet',
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: '/buy-tests',
        builder: (context, state) => const BuyTestsScreen(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/leaderboard',
        builder: (context, state) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/resources',
        builder: (context, state) => const ResourcesScreen(),
      ),
      GoRoute(
        path: '/resources/:id',
        builder: (context, state) {
          final resource = state.extra as ResourceModel;
          return ResourceDetailScreen(resource: resource);
        },
      ),
      GoRoute(
        path: '/past-papers',
        builder: (context, state) => const PastPapersScreen(),
      ),
    ],
  );
}

// Custom Premium Home Screen
class DummyHomeScreen extends StatelessWidget {
  const DummyHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        title: const Text('Entrance Nepal Hub', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.leaderboard_outlined, color: Colors.white),
            onPressed: () => context.push('/leaderboard'),
          ),
          IconButton(
            icon: const Icon(Icons.show_chart, color: Colors.white),
            onPressed: () => context.push('/analytics'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.school, size: 90, color: Color(0xFFC0392B)),
              const SizedBox(height: 24),
              const Text(
                'Welcome to Entrance Nepal',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your Gateway to Engineering Excellence',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 14),
              ),
              const SizedBox(height: 40),
              
              // Mock Test Hub
              ElevatedButton.icon(
                onPressed: () => context.push('/tests'),
                icon: const Icon(Icons.quiz_outlined, color: Colors.white),
                label: const Text('Practice Mock Exams'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC0392B),
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
              const SizedBox(height: 12),

              // Free Resource Library
              ElevatedButton.icon(
                onPressed: () => context.push('/resources'),
                icon: const Icon(Icons.menu_book, color: Colors.white),
                label: const Text('Free Study Library & Notes'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal[800],
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
              const SizedBox(height: 12),

              // Wallet
              ElevatedButton.icon(
                onPressed: () => context.push('/wallet'),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Credit Wallet & Shop'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey[800],
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
