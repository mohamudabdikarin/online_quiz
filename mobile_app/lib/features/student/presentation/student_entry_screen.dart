import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/core/utils/responsive.dart';
import 'student_provider.dart';
import 'student_waiting_screen.dart';

class StudentEntryScreen extends ConsumerStatefulWidget {
  const StudentEntryScreen({super.key});

  @override
  ConsumerState<StudentEntryScreen> createState() => _StudentEntryScreenState();
}

class _StudentEntryScreenState extends ConsumerState<StudentEntryScreen> {
  final _roomController = TextEditingController();
  final _idController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Synchronous Reset: Ensure we start with a clean state immediately
    ref.read(studentProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final studentState = ref.watch(studentProvider);

    ref.listen(studentProvider, (previous, next) {
      // Only navigate if we just joined a NEW quiz (null to non-null transition)
      if (previous?.currentQuiz == null && next.currentQuiz != null && next.error == null) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const StudentWaitingScreen()),
        );
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Top Blue Header
                    Container(
                      height: Responsive.isMobile(context) ? MediaQuery.of(context).size.height * 0.45 : 300,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Color(0xFF1D4ED8), // Vibrant blue
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(40),
                          bottomRight: Radius.circular(40),
                        ),
                      ),
                      child: SafeArea(
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            // Circular Rocket Icon
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.rocket_launch_rounded,
                                size: 48,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Drawer Menu Icon (Absolute positioned if needed, but here simple)
                            const Icon(Icons.menu_rounded, color: Colors.white70, size: 24),
                            const SizedBox(height: 24),
                            const Text(
                              'Join a Quiz',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Enter the room code to start',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    // Entrance Card
                    Padding(
                      padding: EdgeInsets.only(
                        top: Responsive.isMobile(context) ? MediaQuery.of(context).size.height * 0.35 : 220,
                        left: 24,
                        right: 24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 500),
                          child: Container(
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Student Entrance',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1D4ED8),
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 32),
                                
                                // Room Code Field
                                _buildInputField(
                                  label: 'Room Code',
                                  controller: _roomController,
                                  hint: 'ABC123',
                                  icon: Icons.door_front_door_outlined,
                                  textCapitalization: TextCapitalization.characters,
                                ),
                                const SizedBox(height: 20),
                                
                                // Student ID Field
                                _buildInputField(
                                  label: 'Student ID',
                                  controller: _idController,
                                  hint: 'STU-1001',
                                  icon: Icons.badge_outlined,
                                ),
                                const SizedBox(height: 32),
                                
                                // Error Message
                                if (studentState.error != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 24),
                                    child: Text(
                                      studentState.error!,
                                      style: const TextStyle(
                                        color: Color(0xFFEF4444),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  
                                // Enter Room Button
                                SizedBox(
                                  width: double.infinity,
                                  height: 60,
                                  child: ElevatedButton(
                                    onPressed: studentState.isLoading
                                        ? null
                                        : () {
                                            ref.read(studentProvider.notifier).enterExam(
                                                  _roomController.text.trim(),
                                                  _idController.text.trim(),
                                                );
                                          },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1D4ED8),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    child: studentState.isLoading
                                        ? const SizedBox(
                                            height: 24,
                                            width: 24,
                                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                          )
                                        : const Text(
                                            'Enter Room',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 48),
                // Back to Login
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Back to Login',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9), // Very light grey/blue
            borderRadius: BorderRadius.circular(16),
          ),
          child: TextField(
            controller: controller,
            textCapitalization: textCapitalization,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
              prefixIcon: Icon(icon, color: Color(0xFF64748B), size: 22),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}
