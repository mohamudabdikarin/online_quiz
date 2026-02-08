import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_provider.dart';

class ClassDetailsScreen extends ConsumerStatefulWidget {
  final dynamic classId;
  const ClassDetailsScreen({super.key, required this.classId});

  @override
  ConsumerState<ClassDetailsScreen> createState() => _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends ConsumerState<ClassDetailsScreen> {
  @override
  void initState() {
    super.initState();
    debugPrint('🛑 [ClassDetailsScreen] initState called for classId: ${widget.classId}');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('🛑 [ClassDetailsScreen] addPostFrameCallback EXECUTE');
      ref.read(adminProvider.notifier).clearSelectedClass();
      ref.read(adminProvider.notifier).fetchClassDetails(widget.classId);
    });
  }

  @override
  Widget build(BuildContext context) {
    // 1. Efficient State Selection: Only listen to specific changes to minimize rebuilds
    final cls = ref.watch(adminProvider.select((s) => s.selectedClass));
    final isActionLoading = ref.watch(adminProvider.select((s) => s.isActionLoading));
    final error = ref.watch(adminProvider.select((s) => s.error));

    // 2. Handle Loading/Error States Distinctly
    if (isActionLoading && cls == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (cls == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(title: const Text('Class Details'), backgroundColor: Colors.transparent),
        body: Center(child: Text(error ?? 'No class data found')),
      );
    }

    // 3. Prepare Data Efficiently
    final studentsRaw = cls['students'];
    final students = studentsRaw is List ? studentsRaw : [];
    final subjectsRaw = cls['subjects'];
    final subjects = subjectsRaw is List ? subjectsRaw : [];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Premium Background
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            // Ensure we don't trigger multiple overlapping calls
            await ref.read(adminProvider.notifier).fetchClassDetails(widget.classId);
          },
          // 4. Use CustomScrollView with Slivers for High Performance Scrolling
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // HEADER
              SliverToBoxAdapter(
                child: _buildHeader(context, cls),
              ),

              // INFO SECTION
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       // SizedBox removed as header provides spacing

                      // TEACHERS SECTION
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle('Teachers (${(cls['assigned_teachers'] as List?)?.length ?? 0})'),
                          TextButton.icon(
                            onPressed: _showAssignTeacherDialog,
                            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                            label: const Text('Assign Teacher'),
                            style: TextButton.styleFrom(foregroundColor: const Color(0xFF10B981)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if ((cls['assigned_teachers'] as List?)?.isEmpty ?? true)
                        _buildEmptyState('No teachers assigned', Icons.person_off_rounded)
                      else
                        Column(
                          children: (cls['assigned_teachers'] as List).map<Widget>((t) => _buildTeacherTile(t)).toList(),
                        ),
                      const SizedBox(height: 24),

                      // SUBJECTS SECTION
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle('Subjects (${subjects.length})'),
                          TextButton.icon(
                            onPressed: _showAssignSubjectDialog,
                            icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                            label: const Text('Assign Existing Subject'),
                            style: TextButton.styleFrom(foregroundColor: const Color(0xFF10B981)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (subjects.isEmpty)
                        _buildEmptyState('No subjects assigned', Icons.book_outlined)
                      else
                        Column(
                          children: subjects.map<Widget>((s) => _buildSubjectTile(s)).toList(),
                        ),
                      const SizedBox(height: 24),

                      // STUDENTS HEADER
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle('Students (${students.length})'),
                          TextButton.icon(
                            onPressed: _showAssignStudentDialog,
                            icon: const Icon(Icons.person_add_rounded, size: 18),
                            label: const Text('Add Student'),
                            style: TextButton.styleFrom(foregroundColor: const Color(0xFF10B981)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // 5. LAZY LOADED STUDENT LIST (Crucial for Performance)
              if (students.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildEmptyState('No students assigned', Icons.group_off_rounded),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      // Build individual items on demand
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                        child: _buildStudentTile(students[index]),
                      );
                    },
                    childCount: students.length,
                  ),
                ),

              // Bottom Padding
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
        ),
      ),
    );
  }

  // --- PREMIUM UI WIDGETS ---

  Widget _buildHeader(BuildContext context, Map<String, dynamic> cls) {
    final themeColor = const Color(0xFF10B981);
    final studentCount = (cls['students'] as List?)?.length ?? 0;
    final subjectCount = (cls['subjects'] as List?)?.length ?? 0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        bottom: 32,
        left: 24,
        right: 24,
      ),
      decoration: BoxDecoration(
        color: themeColor,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        boxShadow: [
          BoxShadow(
            color: themeColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.class_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      cls['section']?.toString() ?? 'Section A',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            cls['name']?.toString() ?? 'Class Details',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _buildHeaderBadge(Icons.people_outline_rounded, '$studentCount Students'),
              const SizedBox(width: 12),
              _buildHeaderBadge(Icons.book_outlined, '$subjectCount Subjects'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBadge(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.8), size: 16),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w900,
        color: Color(0xFF64748B),
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Color(0xFFF8FAFC), shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: const Color(0xFFCBD5E1)),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentTile(dynamic studentRaw) {
    if (studentRaw is! Map<String, dynamic>) return const SizedBox.shrink();
    final student = studentRaw;
    
    final firstName = student['first_name']?.toString() ?? '';
    final lastName = student['last_name']?.toString() ?? '';
    final fullName = '$firstName $lastName'.trim();
    final displayName = fullName.isEmpty ? (student['username']?.toString() ?? 'Student') : fullName;
    final studentId = student['id'] ?? student['_id'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFF8FAFC),
            child: Text(
              displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S',
              style: const TextStyle(color: Color(0xFF475569), fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F172A), fontSize: 15),
                ),
                Text(
                  student['email']?.toString() ?? student['username']?.toString() ?? 'No contact',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.remove_circle_outline_rounded, color: Color(0xFFF43F5E), size: 18),
            ),
            onPressed: () => _removeStudent(studentId),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectTile(dynamic subject) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.book_outlined, color: Color(0xFF10B981), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              subject['name']?.toString() ?? 'Unnamed Subject',
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F172A), fontSize: 15),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.grey, size: 20),
            onPressed: () => _removeSubject(subject['id'] ?? subject['_id']), 
          ),
        ],
      ),
    );
  }

  void _removeSubject(String subjectId) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Remove Subject'),
          content: const Text('Are you sure you want to remove this subject from the class?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Remove'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await ref.read(adminProvider.notifier).removeSubject(widget.classId, subjectId);
      }
  }



  void _showAssignStudentDialog() async {
    try {
      await ref.read(adminProvider.notifier).fetchUsers(type: 'Student', unassignedOnly: true);
      if (!mounted) return;
      
      final state = ref.read(adminProvider);
      final allUsers = state.users;
      final currentStudents = (state.selectedClass?['students'] as List?)
          ?.map((s) => s['id']?.toString())
          .whereType<String>()
          .toList() ?? [];
          
      final availableStudents = allUsers.where((u) {
        final userId = u['id']?.toString();
        return userId != null && !currentStudents.contains(userId);
      }).toList();

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    const Icon(Icons.person_add_rounded, color: Color(0xFF10B981), size: 28),
                    const SizedBox(width: 16),
                    const Text('Assign Students', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    const Spacer(),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: availableStudents.isEmpty
                    ? const Center(child: Text('No more students available to add'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: availableStudents.length,
                        itemBuilder: (context, index) {
                          final s = availableStudents[index];
                          final name = '${s['first_name'] ?? ''} ${s['last_name'] ?? ''}'.trim();
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFECFDF5),
                              child: Text(name.isNotEmpty ? name[0] : 'S', style: const TextStyle(color: Color(0xFF10B981))),
                            ),
                            title: Text(name.isEmpty ? (s['username'] ?? 'Student') : name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(s['username'] ?? 'No Username'),
                            trailing: const Icon(Icons.add_circle_outline, color: Color(0xFF10B981)),
                            onTap: () async {
                              Navigator.pop(context);
                              await ref.read(adminProvider.notifier).assignStudent(widget.classId, s['id']);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load students: $e')));
      }
    }
  }

  void _showAssignSubjectDialog() async {
    try {
      await ref.read(adminProvider.notifier).fetchSubjects();
      if (!mounted) return;
      
      final state = ref.read(adminProvider);
      final allSubjects = state.subjects;
      
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Assign Subject', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
              ),
              const Divider(height: 1),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
                child: allSubjects.isEmpty
                    ? const Padding(padding: EdgeInsets.all(40), child: Text('No subjects found in the system'))
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: allSubjects.length,
                        itemBuilder: (context, index) {
                          final sub = allSubjects[index];
                          return ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.book_outlined, color: Color(0xFF10B981)),
                            ),
                            title: Text(sub['name'] ?? 'Subject', style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(sub['description'] ?? ''),
                            onTap: () async {
                              Navigator.pop(context);
                              await ref.read(adminProvider.notifier).assignSubject(widget.classId, sub['id']);
                            },
                          );
                        },
                      ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load subjects: $e')));
      }
    }
  }

  void _removeStudent(dynamic studentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Student'),
        content: const Text('Are you sure you want to remove this student from the class?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(adminProvider.notifier).removeStudent(widget.classId, studentId);
    }
  }

  Widget _buildTeacherTile(dynamic teacher) {
    final name = '${teacher['first_name'] ?? ''} ${teacher['last_name'] ?? ''}'.trim();
    final displayName = name.isEmpty ? (teacher['user_id'] ?? 'Teacher') : name;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.person_pin_rounded, color: Color(0xFF10B981), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F172A), fontSize: 15),
                ),
                Text(
                  teacher['user_id'] ?? 'ID Not Available',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.grey, size: 20),
            onPressed: () => _removeTeacher(teacher['id'] ?? teacher['_id']),
          ),
        ],
      ),
    );
  }

  void _removeTeacher(dynamic teacherId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Teacher'),
        content: const Text('Are you sure you want to remove this teacher from the class?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(adminProvider.notifier).removeTeacher(widget.classId, teacherId);
    }
  }

  void _showAssignTeacherDialog() async {
    try {
      await ref.read(adminProvider.notifier).fetchTeachers();
      if (!mounted) return;
      
      final state = ref.read(adminProvider);
      final allTeachers = state.teachers;
      final currentTeachers = (state.selectedClass?['assigned_teachers'] as List?)
          ?.map((t) => t['id']?.toString())
          .whereType<String>()
          .toList() ?? [];
          
      final availableTeachers = allTeachers.where((t) {
        final teacherId = t['id']?.toString();
        return teacherId != null && !currentTeachers.contains(teacherId);
      }).toList();

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    const Icon(Icons.person_pin_rounded, color: Color(0xFF10B981), size: 28),
                    const SizedBox(width: 16),
                    const Text('Assign Teachers', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    const Spacer(),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: availableTeachers.isEmpty
                    ? const Center(child: Text('No more teachers available to add'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: availableTeachers.length,
                        itemBuilder: (context, index) {
                          final t = availableTeachers[index];
                          final name = '${t['first_name'] ?? ''} ${t['last_name'] ?? ''}'.trim();
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFECFDF5),
                              child: Text(name.isNotEmpty ? name[0] : 'T', style: const TextStyle(color: Color(0xFF10B981))),
                            ),
                            title: Text(name.isEmpty ? (t['username'] ?? 'Teacher') : name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(t['user_id'] ?? 'No ID'),
                            trailing: const Icon(Icons.add_circle_outline, color: Color(0xFF10B981)),
                            onTap: () async {
                              Navigator.pop(context);
                              await ref.read(adminProvider.notifier).assignTeacher(widget.classId, t['id']);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load teachers: $e')));
      }
    }
  }
}
