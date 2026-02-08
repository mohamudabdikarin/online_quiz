import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/core/theme/app_theme.dart';

import 'package:mobile_app/features/auth/presentation/auth_provider.dart';
import 'package:mobile_app/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_dashboard_screen.dart';
import 'package:mobile_app/features/student/presentation/student_entry_screen.dart';
import 'package:mobile_app/features/auth/presentation/landing_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}
class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Online Quiz System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    if (authState.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final user = authState.user;
    if (user == null) {
      return const LandingScreen();
    }
    try {
      final role = (user.role).toLowerCase();
      if (role == 'admin') {
        return const AdminDashboardScreen();
      } else if (role == 'teacher') {
        return const TeacherDashboardScreen();
      } else {
        return const StudentEntryScreen();
      }
    } catch (e) {
      debugPrint('Error in AuthWrapper: $e');
      return const LandingScreen();
    }
  }
}
