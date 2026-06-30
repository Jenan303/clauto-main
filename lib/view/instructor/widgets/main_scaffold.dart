import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/screen_index_provider.dart';
import 'app_sidebar.dart';
import '../../../core/theme/app_theme.dart';
import '../home/home_screen.dart';
import '../groups/groups_screen.dart';
import '../reserve_classroom/reserve_classroom_screen.dart';
import '../attendance/attendance_screen.dart';
import '../my_reservations/my_reservations_screen.dart';
import '../reports/reports_screen.dart';
import '../notifications/notifications_screen.dart';

class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  final List<Widget> _screens = const [
    InstructorHomeScreen(),
    GroupsScreen(),
    ReserveClassroomScreen(),
    AttendanceScreen(),
    MyReservationsScreen(),
    ReportsScreen(),
    NotificationsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(screenIndexProvider);
    final isDesktop = MediaQuery.of(context).size.width > 800;
    return Scaffold(
      appBar: isDesktop ? null : AppBar(
        title: const Text('Instructor Portal'),
        backgroundColor: AppTheme.white,
        foregroundColor: AppTheme.textDark,
        elevation: 0,
      ),
      drawer: isDesktop ? null : Drawer(
        child: AppSidebar(
          selectedIndex: index,
          onItemSelected: (index) {
            setState(() {
              ref.read(screenIndexProvider.notifier).state = index;
            });
            Scaffold.maybeOf(context)?.closeDrawer();
          },
        ),
      ),
      body: Row(
        children: [
          // Sidebar
          if (isDesktop)
            AppSidebar(
              selectedIndex: index,
              onItemSelected: (index) {
                setState(() {
                  ref.read(screenIndexProvider.notifier).state = index;
                });
              },
            ),
          // Vertical divider
          if (isDesktop) Container(width: 1, color: AppTheme.border),
          // Main content
          Expanded(child: _screens[index]),
        ],
      ),
    );
  }
}
