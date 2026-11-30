import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'admin_login_screen.dart';
import 'manage_users_screen.dart';
import 'manage_topics_screen.dart';
import 'manage_question_bank_screen.dart';
import 'manage_practice_screen.dart';
import 'manage_exams_screen.dart';
import 'manage_arena_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final Map adminProfile;

  const AdminDashboardScreen({
    super.key,
    required this.adminProfile,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    ManageUsersScreen(),
    ManageTopicsScreen(),
    ManageQuestionBankScreen(),
    ManagePracticeScreen(),
    ManageExamsScreen(),
    ManageArenaScreen(),
  ];

  final List<String> _titles = const [
    'Quản lý Tài khoản & Phân quyền',
    'Quản lý Chủ đề Ôn tập',
    'Ngân hàng Câu hỏi & Định mức Độ khó',
    'Quản lý Bộ đề Ôn tập (Luyện tập)',
    'Quản lý Đề thi Chính thức',
    'Quản lý Đấu trường & Giải đấu',
  ];

  final List<({String label, IconData icon, IconData selectedIcon})>
      _navItems = const [
    (
      label: 'Tài khoản',
      icon: Icons.people_alt_outlined,
      selectedIcon: Icons.people_alt
    ),
    (
      label: 'Chủ đề',
      icon: Icons.category_outlined,
      selectedIcon: Icons.category
    ),
    (
      label: 'Ngân hàng câu hỏi',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2
    ),
    (
      label: 'Đề ôn tập',
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book
    ),
    (
      label: 'Đề thi chính thức',
      icon: Icons.assignment_outlined,
      selectedIcon: Icons.assignment
    ),
    (
      label: 'Đấu trường & Giải đấu',
      icon: Icons.emoji_events_outlined,
      selectedIcon: Icons.emoji_events
    ),
  ];

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
      (route) => false,
    );
  }

  Widget _buildMobileDrawer(String adminName, String adminEmail) {
    return Drawer(
      backgroundColor: const Color(0xFF0F172A),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/logo_app.png',
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'IT QUIZ ADMIN',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 17,
                    backgroundColor: Color(0xFFDBEAFE),
                    backgroundImage: AssetImage('assets/admin.png'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          adminName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          adminEmail,
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _navItems.length,
                itemBuilder: (ctx, idx) {
                  final item = _navItems[idx];
                  final selected = _selectedIndex == idx;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF2563EB)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        selected ? item.selectedIcon : item.icon,
                        color:
                            selected ? Colors.white : const Color(0xFF94A3B8),
                        size: 21,
                      ),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          color:
                              selected ? Colors.white : const Color(0xFFCBD5E1),
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      onTap: () {
                        setState(() => _selectedIndex = idx);
                        Navigator.pop(ctx);
                      },
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextButton.icon(
                onPressed: _logout,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFF87171),
                  backgroundColor: const Color(0xFFF87171).withOpacity(0.12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text(
                  'Đăng xuất',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.adminProfile;
    final adminName = (profile['HoTen'] ?? 'Admin').toString();
    final adminEmail = (profile['Email'] ?? '').toString();
    final size = MediaQuery.of(context).size;
    final useDrawer = size.width < 1024 || size.height < 650;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: useDrawer ? _buildMobileDrawer(adminName, adminEmail) : null,
      appBar: useDrawer
          ? AppBar(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0F172A),
              elevation: 0.5,
              title: Text(
                _titles[_selectedIndex],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: const [
                Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: Color(0xFFDBEAFE),
                    backgroundImage: AssetImage('assets/admin.png'),
                  ),
                ),
              ],
            )
          : null,
      body: Row(
        children: [
          if (!useDrawer)
            NavigationRail(
              selectedIndex: _selectedIndex,
              extended: size.width >= 1200,
              backgroundColor: const Color(0xFF0F172A),
              unselectedIconTheme:
                  const IconThemeData(color: Color(0xFF94A3B8)),
              selectedIconTheme: const IconThemeData(color: Colors.white),
              unselectedLabelTextStyle:
                  const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
              selectedLabelTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              indicatorColor: const Color(0xFF2563EB),
              onDestinationSelected: (idx) =>
                  setState(() => _selectedIndex = idx),
              leading: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/logo_app.png',
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                    if (size.width >= 1200) ...[
                      const SizedBox(width: 12),
                      const Text(
                        'IT QUIZ ADMIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: _navItems
                  .map(
                    (e) => NavigationRailDestination(
                      icon: Icon(e.icon),
                      selectedIcon: Icon(e.selectedIcon),
                      label: Text(e.label),
                    ),
                  )
                  .toList(),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(
                        bottom: 20, left: 12, right: 12),
                    child: size.width >= 1200
                        ? TextButton.icon(
                            onPressed: _logout,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFF87171),
                              backgroundColor:
                                  const Color(0xFFF87171).withOpacity(0.12),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.logout_rounded, size: 20),
                            label: const Text(
                              'Đăng xuất',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          )
                        : IconButton(
                            tooltip: 'Đăng xuất',
                            onPressed: _logout,
                            icon: const Icon(Icons.logout_rounded,
                                color: Color(0xFFF87171)),
                          ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                if (!useDrawer)
                  Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border:
                          Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _titles[_selectedIndex],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              adminName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              adminEmail,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        const CircleAvatar(
                          radius: 20,
                          backgroundColor: Color(0xFFDBEAFE),
                          backgroundImage: AssetImage('assets/admin.png'),
                        )
                      ],
                    ),
                  ),
                Expanded(child: _pages[_selectedIndex]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}