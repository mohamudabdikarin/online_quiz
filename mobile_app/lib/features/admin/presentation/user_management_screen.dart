import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_provider.dart';
import 'reports_screen.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/responsive.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  final bool isBottomTab;
  const UserManagementScreen({super.key, this.isBottomTab = false});

  @override
  ConsumerState<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedRole = 'All';
  int _selectedIndex = 1;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminProvider.notifier).fetchUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(adminProvider.select((s) => s.users));
    final isInitialLoading = ref.watch(adminProvider.select((s) => s.isInitialLoading));
    final bgColor = const Color(0xFFF8FAFC);

    // Filter Logic
    final filteredUsers = users.where((u) {
      final name = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.toLowerCase();
      final username = (u['username'] ?? '').toLowerCase();
      final email = (u['email'] ?? '').toLowerCase();
      final matchesSearch = name.contains(_searchQuery) || username.contains(_searchQuery) || email.contains(_searchQuery);
      
      final role = (u['user_type'] ?? 'Student').toString();
      final matchesRole = _selectedRole == 'All' || role.toLowerCase() == _selectedRole.toLowerCase();
      
      return matchesSearch && matchesRole;
    }).toList();

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              _buildEmeraldHeader(context, filteredUsers.length, users.length),
              Expanded(
                child: isInitialLoading
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                        children: [
                          // Search and Filters
                          _buildSearchAndFilters(),
                          
                          // User List
                          Expanded(
                            child: _UserList(users: filteredUsers),
                          ),

                          // Add User Button at Bottom
                          _buildAddUserButton(context),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.isBottomTab 
          ? null 
          : Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BottomNavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                isSelected: _selectedIndex == 0,
                onTap: () {
                  setState(() => _selectedIndex = 0);
                  Navigator.pop(context);
                },
              ),
              _BottomNavItem(
                icon: Icons.people_alt_rounded,
                label: 'Users',
                isSelected: _selectedIndex == 1,
                onTap: () => setState(() => _selectedIndex = 1),
              ),
              _BottomNavItem(
                icon: Icons.settings_suggest_rounded,
                label: 'Classes',
                isSelected: _selectedIndex == 2,
                onTap: () {
                  setState(() => _selectedIndex = 2);
                  // Since we are already deeper in the stack, we could pop and then push 
                  // or just replace. For simplicity, pop to home then push classes.
                  Navigator.pop(context);
                  // This is a bit hacky, but works for quick nav
                },
              ),
              _BottomNavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Reports',
                isSelected: _selectedIndex == 3,
                onTap: () {
                   setState(() => _selectedIndex = 3);
                   Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const ReportsScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmeraldHeader(BuildContext context, int filteredCount, int totalUsers) {
    final themeColor = const Color(0xFF10B981);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        bottom: 40,
        left: 24,
        right: 24,
      ),
      decoration: BoxDecoration(
        color: themeColor,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (!widget.isBottomTab)
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                ),
              )
              else 
                const SizedBox(width: 44, height: 44),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'Manage Users',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$filteredCount of $totalUsers users',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search users...',
                hintStyle: TextStyle(color: Color(0xFF94A3B8)),
                prefixIcon: Icon(Icons.search_rounded, color: Color(0xFF94A3B8)),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Filter Pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Student', 'Teacher', 'Admin'].map((role) {
                final isSelected = _selectedRole == role;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedRole = role),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF10B981) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        role,
                        style: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddUserButton(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: ElevatedButton(
        onPressed: () => _showUserForm(context, ref),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF10B981),
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Add New User',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showUserForm(BuildContext context, WidgetRef ref, [Map<String, dynamic>? user]) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _UserFormDialog(user: user),
    );

    if (result != null && mounted && user == null) {
      // result is the newly created user data
      _showSuccessPopup(result);
    }
  }

  void _showSuccessPopup(Map<String, dynamic> userData) {
    final role = (userData['user_type'] ?? userData['role'] ?? 'Student').toString();
    final userId = userData['user_id']?.toString() ?? 'N/A';
    final password = userData['password']?.toString() ?? 'N/A';
    final showPassword = role == 'Admin' || role == 'Teacher';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 48),
              ),
              const SizedBox(height: 20),
              const Text(
                'User Created Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 12),
              Text(
                'Please share these login credentials with the user.',
                textAlign: TextAlign.center,
                style: TextStyle(color: const Color(0xFF64748B), fontSize: 14),
              ),
              const SizedBox(height: 24),
              _buildCredentialCard('User ID', userId, true),
              if (showPassword) ...[
                const SizedBox(height: 12),
                _buildCredentialCard('Password', password, true),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Got it', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCredentialCard(String label, String value, bool canCopy) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), fontFamily: 'monospace')),
              ],
            ),
          ),
          if (canCopy)
            IconButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label copied to clipboard'), duration: const Duration(seconds: 1)),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF10B981)),
            ),
        ],
      ),
    );
  }
}

class _UserList extends ConsumerWidget {
  final List<dynamic> users;

  const _UserList({required this.users});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (users.isEmpty) {
      return const Center(child: Text('No users found'));
    }

    final isMobile = Responsive.isMobile(context);
    final crossAxisCount = isMobile ? 1 : (Responsive.isTablet(context) ? 2 : 3);

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 0, // Cards have vertical margin already
        mainAxisExtent: 260, // Fixed height for consistency in grid
      ),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];
        final role = user['user_type'] ?? 'Student';
        final isActive = (user['status'] ?? 'Active') == 'Active';
        final fullName = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
        final email = user['email'] ?? 'No email';
        final phone = user['phone'] ?? 'No phone';

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Avatar with Initials
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981), // Emerald Green
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        (user['first_name']?[0] ?? 'U').toUpperCase() + (user['last_name']?[0] ?? '').toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // User Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                fullName.isEmpty ? (user['username'] ?? 'Unknown') : fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            // Status Dot
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: isActive ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Role Badge
                        Row(
                          children: [
                            Flexible(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF10B981).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        role,
                                        style: const TextStyle(
                                          color: Color(0xFF10B981),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    if (role == 'Student') ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        'Class 10A', // Placeholder for class
                                        style: TextStyle(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                user['user_id'] ?? user['username'] ?? 'ID: --',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Contact Info with Icons
                        Row(
                          children: [
                            const Icon(Icons.email_outlined, size: 14, color: Color(0xFF94A3B8)),
                            const SizedBox(width: 8),
                            Text(
                              email,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.phone_outlined, size: 14, color: Color(0xFF94A3B8)),
                            const SizedBox(width: 8),
                            Text(
                              phone,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => showDialog(
                        context: context,
                        builder: (context) => _UserFormDialog(user: user),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.1),
                        foregroundColor: const Color(0xFF10B981),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Edit', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                         await ref.read(adminProvider.notifier).updateUser(
                          user['id'], 
                          {'status': isActive ? 'Inactive' : 'Active'}
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (isActive ? const Color(0xFFEF4444) : const Color(0xFF10B981)).withValues(alpha: 0.1),
                        foregroundColor: isActive ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        isActive ? 'Deactivate' : 'Activate',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}



class _UserFormDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic>? user;

  const _UserFormDialog({this.user});

  @override
  ConsumerState<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends ConsumerState<_UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late String _userType;
  late String? _gender;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.user?['first_name'] ?? '');
    _lastNameController = TextEditingController(text: widget.user?['last_name'] ?? '');
    _emailController = TextEditingController(text: widget.user?['email'] ?? '');
    _phoneController = TextEditingController(text: widget.user?['phone'] ?? '');
    _userType = widget.user?['user_type'] ?? 'Student';
    _gender = widget.user?['gender'];
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      clipBehavior: Clip.antiAlias,
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: BoxConstraints(maxWidth: 600, maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 32, 28, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.user == null ? 'Add New User' : 'Edit User',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF1F5F9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            
            // Form Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabeledField(
                        'First Name',
                        _buildPremiumTextField(
                          controller: _firstNameController,
                          hint: 'Enter first name',
                          icon: Icons.person_outline_rounded,
                          validator: (v) {
                            if (v?.isEmpty == true) return 'Required';
                            if (RegExp(r'[0-9]').hasMatch(v!)) return 'No numbers allowed';
                            return null;
                          },
                        ),
                      ),
                      _buildLabeledField(
                        'Last Name',
                        _buildPremiumTextField(
                          controller: _lastNameController,
                          hint: 'Enter last name',
                          icon: Icons.person_outline_rounded,
                          validator: (v) {
                            if (v?.isEmpty == true) return 'Required';
                            if (RegExp(r'[0-9]').hasMatch(v!)) return 'No numbers allowed';
                            return null;
                          },
                        ),
                      ),
                      _buildLabeledField(
                        'Role',
                        DropdownButtonFormField<String>(
                          initialValue: _userType,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1E293B), fontSize: 14),
                          decoration: _minimalInputDecoration(Icons.admin_panel_settings_outlined),
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          items: ['Student', 'Teacher', 'Admin'].map((String value) {
                            return DropdownMenuItem<String>(value: value, child: Text(value));
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _userType = v);
                          },
                        ),
                      ),
                      _buildLabeledField(
                        'Biological Gender',
                        Row(
                          children: [
                            Expanded(child: _buildGenderCard('Male', Icons.male_rounded)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildGenderCard('Female', Icons.female_rounded)),
                          ],
                        ),
                      ),
                      _buildLabeledField(
                        'Phone Connection',
                        _buildPremiumTextField(
                          controller: _phoneController,
                          icon: Icons.phone_android_rounded,
                          hint: '+252...',
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            if (v != null && v.isNotEmpty) {
                              if (!RegExp(r'^(?:0?(?:61|62|68|77))\d{7}$').hasMatch(v)) {
                                return 'Must be 061/062/068/077 + 7 digits'; 
                              }
                            }
                            return null;
                          },
                        ),
                      ),
                      _buildLabeledField(
                        'Official Email',
                        _buildPremiumTextField(
                          controller: _emailController,
                          icon: Icons.mail_outline_rounded,
                          hint: 'name@school.edu',
                          keyboardType: TextInputType.emailAddress,
                          errorText: _emailError,
                          onChanged: (v) {
                            if (_emailError != null) setState(() => _emailError = null);
                          },
                          validator: (v) {
                            if (v != null && v.isNotEmpty) {
                              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
                                return 'Invalid email address';
                              }
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF1F5F9),
                                foregroundColor: const Color(0xFF64748B),
                                elevation: 0,
                                minimumSize: const Size(0, 56),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (!_formKey.currentState!.validate()) return;

                                final data = {
                                  'first_name': _firstNameController.text,
                                  'last_name': _lastNameController.text,
                                  'email': _emailController.text,
                                  'phone': _phoneController.text,
                                  'gender': _gender,
                                  'user_type': _userType,
                                  'status': 'Active', // Default to active on creation
                                };
                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(context);
                                dynamic result;
                                setState(() => _emailError = null);
                                
                                if (widget.user == null) {
                                  result = await ref.read(adminProvider.notifier).createUser(data);
                                } else {
                                  final success = await ref.read(adminProvider.notifier).updateUser(widget.user!['id'], data);
                                  result = success ? true : null;
                                }

                                if (result != null && mounted) {
                                  nav.pop(result);
                                } else if (mounted) {
                                  final error = ref.read(adminProvider).error;
                                  if (error != null && error.toLowerCase().contains('email')) {
                                    setState(() => _emailError = error);
                                  } else if (error != null) {
                                    messenger.showSnackBar(
                                      SnackBar(content: Text(error), backgroundColor: Colors.red),
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(0, 56),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: Text(
                                widget.user == null ? 'Add User' : 'Save',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabeledField(String label, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _buildGenderCard(String gender, IconData icon) {
    final isSelected = _gender == gender;
    final color = const Color(0xFF10B981);
    
    return InkWell(
      onTap: () => setState(() => _gender = gender),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? color : const Color(0xFF64748B), size: 20),
            const SizedBox(width: 8),
            Text(
              gender,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? color : const Color(0xFF64748B),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _minimalInputDecoration(IconData icon) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: const Color(0xFF10B981), size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFF1F5F9), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF10B981), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    );
  }

  Widget _buildPremiumTextField({
    required TextEditingController controller,
    required IconData icon,
    String? hint,
    String? errorText,
    void Function(String)? onChanged,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      keyboardType: keyboardType,
      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1E293B), fontSize: 14),
      decoration: _minimalInputDecoration(icon).copyWith(
        hintText: hint,
        errorText: errorText,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.normal, fontSize: 14),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final themeColor = const Color(0xFF10B981);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? themeColor.withValues(alpha: 0.1) : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isSelected ? themeColor : const Color(0xFF94A3B8),
              size: 26,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? themeColor : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
