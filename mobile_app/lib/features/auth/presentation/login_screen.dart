import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_provider.dart';
import 'package:mobile_app/features/student/presentation/student_provider.dart';
import 'package:mobile_app/features/student/presentation/student_waiting_screen.dart';
import 'package:mobile_app/features/auth/presentation/forgot_password_screen.dart';
import 'package:mobile_app/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_dashboard_screen.dart';
import 'package:mobile_app/features/student/presentation/student_entry_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String role;
  const LoginScreen({super.key, this.role = 'Teacher'});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final studentState = ref.watch(studentProvider);
    final isAdmin = widget.role == 'Administrator';
    final isStudent = widget.role == 'Student';
    
    // Listen for successful authentication
    ref.listen(authProvider, (previous, next) {
      if (next.user != null && previous?.user == null) {
        debugPrint('Login successful: ${next.user?.email}, Role: ${next.user?.role}');
        
        // Use explicit navigation to ensure we hit the right dashboard and clear the stack
        final role = next.user!.role.toLowerCase();
        Widget dashboard;
        if (role == 'admin') {
          dashboard = const AdminDashboardScreen();
        } else if (role == 'teacher') {
          dashboard = const TeacherDashboardScreen();
        } else {
          dashboard = const StudentEntryScreen();
        }

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => dashboard),
          (route) => false,
        );
      }
    });

    // Listen for student successful entry
    ref.listen(studentProvider, (previous, next) {
      if (next.currentQuiz != null && next.error == null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const StudentWaitingScreen()),
        );
      }
    });
    
    // Theme Colors based on role
    final Color primaryColor = isStudent 
        ? const Color(0xFF1D4ED8) // Student Blue
        : (isAdmin ? const Color(0xFF10B981) : const Color(0xFFA855F7)); // Teacher Purple
        
    final primaryGradient = isStudent
        ? LinearGradient(colors: [primaryColor, primaryColor]) // Solid for student
        : (isAdmin 
            ? const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)])
            : const LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF9333EA)], begin: Alignment.topLeft, end: Alignment.bottomRight));
    
    final themeColor = isStudent 
        ? const Color(0xFF1D4ED8) 
        : (isAdmin ? const Color(0xFF10B981) : const Color(0xFFA855F7));
        
    final bgColor = const Color(0xFFF8FAFC); 

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: Colors.grey[800]),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
            children: [
              const SizedBox(height: 10),
              // Icon Header
              Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: isStudent ? primaryColor : null,
                    gradient: isStudent ? null : primaryGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: themeColor.withValues(alpha: 0.3),
                        blurRadius: 25,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(
                    isStudent ? Icons.school_rounded : (isAdmin ? Icons.shield_rounded : Icons.people_alt_rounded),
                    color: Colors.white,
                    size: 44,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                isStudent ? 'Student Login' : (isAdmin ? 'Admin Login' : 'Teacher Login'),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isStudent 
                    ? 'Sign in to access your quizzes' 
                    : (isAdmin ? 'System administration portal' : 'Manage your quizzes and students'),
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 48),
              
                  // Login Form
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel(isStudent ? 'Room Code' : 'Email or User ID'),
                      const SizedBox(height: 10),
                      _buildTextField(
                        controller: _emailController,
                        hint: isStudent ? 'e.g. QUIZ-123' : (isAdmin ? 'Admin ID or Email' : 'Teacher ID or Email'),
                        icon: isStudent ? Icons.meeting_room_rounded : Icons.mail_outline_rounded,
                        themeColor: themeColor,
                        textCapitalization: isStudent ? TextCapitalization.characters : TextCapitalization.none,
                      ),
                      const SizedBox(height: 24),
                      _buildLabel(isStudent ? 'Student ID' : 'Password'),
                      const SizedBox(height: 10),
                      _buildTextField(
                        controller: _passwordController,
                        hint: isStudent ? 'Enter your ID' : 'Enter your password',
                        icon: isStudent ? Icons.badge_rounded : Icons.lock_outline_rounded,
                        isPassword: !isStudent,
                        obscureText: isStudent ? false : _obscurePassword,
                        onTogglePassword: () => setState(() => _obscurePassword = !_obscurePassword),
                        themeColor: themeColor,
                      ),
                  const SizedBox(height: 16),
                  if (!isStudent)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
                          );
                        },
                        child: Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: themeColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  SizedBox(height: isStudent ? 40 : 32),
                  if (authState.error != null || (isStudent && studentState.error != null))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red[100]!),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                (isStudent ? studentState.error : authState.error) ?? 'An error occurred',
                                style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  // Sign In Button
                  Container(
                    width: double.infinity,
                    height: 60,
                    decoration: BoxDecoration(
                      color: isStudent ? primaryColor : null,
                      gradient: isStudent ? null : primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: themeColor.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: (authState.isLoading || studentState.isLoading)
                          ? null
                          : () {
                              if (isStudent) {
                                ref.read(studentProvider.notifier).enterExam(
                                      _emailController.text.trim(),
                                      _passwordController.text.trim(),
                                    );
                              } else {
                                ref.read(authProvider.notifier).login(
                                      _emailController.text.trim(),
                                      _passwordController.text.trim(),
                                    );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: (authState.isLoading || studentState.isLoading)
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isStudent ? 'Enter Quiz' : 'Sign In',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 10),
                                Icon(isStudent ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded, size: 22),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),
              const SizedBox(height: 20),
              const SizedBox(height: 20),
            ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: Color(0xFF1E293B),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool? obscureText,
    VoidCallback? onTogglePassword,
    Color? themeColor,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
        child: TextField(
          controller: controller,
          obscureText: obscureText ?? false,
          textCapitalization: textCapitalization,
          style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF1E293B)),
          decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 15, fontWeight: FontWeight.w400),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Icon(icon, color: const Color(0xFF94A3B8), size: 24),
          ),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    (obscureText ?? true) ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    color: const Color(0xFF94A3B8),
                    size: 20,
                  ),
                  onPressed: onTogglePassword,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        ),
      ),
    );
  }
}
