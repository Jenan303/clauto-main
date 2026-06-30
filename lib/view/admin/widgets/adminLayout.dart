import 'package:clauto/view/admin/widgets/app_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/screen_index_provider.dart';
import '../admin_reservations_screen/admin_reservations_screen.dart';
import '../devices/devices_screen.dart';
import '../home_screen/admin_home.dart';
import '../profiles/admin_users_screen.dart';

class AdminLayout extends ConsumerStatefulWidget {
  const AdminLayout({super.key});

  @override
  ConsumerState createState() => _AdminLayoutState();
}

class _AdminLayoutState extends ConsumerState<AdminLayout> {
  final List<Widget> _screens = const [
    AdminHomeScreen(),
    AdminUsersScreen(),
    DevicesScreen(),
    AdminReservationsScreen(), //added
  ];

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(screenIndexProvider);

    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: isDesktop ? null : AppBar(
        title: const Text('Admin Portal'),
        backgroundColor: AppTheme.white,
        foregroundColor: AppTheme.textDark,
        elevation: 0,
      ),
      drawer: isDesktop ? null : Drawer(
        child: AdminAppSidebar(
          selectedIndex: index,
          onItemSelected: (x) {
            setState(() {
              ref.read(screenIndexProvider.notifier).state = x;
            });
            Scaffold.maybeOf(context)?.closeDrawer();
          },
        ),
      ),
      body: Row(
        children: [
          // Sidebar
          if (isDesktop)
            AdminAppSidebar(
              selectedIndex: index,
              onItemSelected: (x) {
                setState(() {
                  ref.read(screenIndexProvider.notifier).state = x;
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
