import 'package:classtrack/feature/attendance/presentation/view/screens/student_session_tab.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/teacher_session_tab.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/student_classes_screen.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/teacher_classes_screen.dart';
import 'package:classtrack/feature/profile/presentation/view/screens/result_profile_screen.dart';
import 'package:flutter/material.dart';

/// Main bottom-navigation shell: Classes / Session / Profile.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isTeacher = widget.user.role == UserRole.teacher;
    final pages = <Widget>[
      isTeacher
          ? TeacherClassesScreen(teacher: widget.user)
          : StudentClassesScreen(student: widget.user),
      isTeacher
          ? TeacherSessionTab(teacher: widget.user)
          : StudentSessionTab(student: widget.user),
      ResultProfileScreen(user: widget.user),
    ];
    return Scaffold(
      body: IndexedStack(index: _selectedTabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTabIndex,
        onDestinationSelected: (int index) {
          setState(() => _selectedTabIndex = index);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.class_outlined),
            selectedIcon: Icon(Icons.class_),
            label: 'Classes',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Session',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
