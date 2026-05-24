import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lotus/screens/certificate.dart';
import 'package:intl/intl.dart';

import 'attendance.dart';
import 'calendar.dart';
import 'notification.dart';
import 'profile.dart';
import 'community.dart';
import 'homework.dart';
import 'reports.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class Task {
  String id;
  String title;
  String dueDate;
  bool completed;

  Task({
    required this.id,
    required this.title,
    required this.dueDate,
    required this.completed,
  });

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'],
      title: map['title'],
      dueDate: map['due_date'],
      completed: map['completed'],
    );
  }
}

class _HomePageState extends State<HomePage> {
  final Color primaryColor = const Color(0xFF4F46E5);
  final Color accentColor = const Color(0xFFEEF2FF);

  String _greetingText = 'Hi, ...';

  int selectedIndex = 0;

  final PageController alertController = PageController(viewportFraction: 0.92);

  List<Map<String, dynamic>> alerts = [];

  bool loadingAlerts = true;

  int currentAlert = 0;

  RealtimeChannel? alertChannel;

  List<Task> tasks = [];

  RealtimeChannel? todoChannel;

  int unreadMessages = 0;
  int pendingFriendRequests = 0;
  int unreadSystemNotifications = 0;
  int unreadReportsCount = 0;
  int unreadHomeworkCount = 0;
  int unreadAchievementsCount = 0;
  RealtimeChannel? notificationBadgeChannel;

  Future<void> _loadGreeting() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) return;

      final res = await Supabase.instance.client
          .from('profiles')
          .select('username')
          .eq('id', user.id)
          .maybeSingle();

      final username = (res?['username'] as String?)?.trim();

      if (username != null && username.isNotEmpty && mounted) {
        setState(() {
          _greetingText = 'Hi, $username';
        });
      }
    } catch (e) {
      debugPrint('Failed to load greeting: $e');
    }
  }

  Future<void> loadAlerts() async {
    try {
      final response = await Supabase.instance.client
          .from('alerts')
          .select()
          .order('created_at', ascending: false);

      final now = DateTime.now();

      final validAlerts = response.where((alert) {
        final createdAt = DateTime.parse(alert['created_at']);
        final int durationValue = alert['duration_value'];
        final String durationUnit = alert['duration_unit'];

        Duration duration;
        switch (durationUnit) {
          case 'day':
            duration = Duration(days: durationValue);
            break;
          case 'week':
            duration = Duration(days: durationValue * 7);
            break;
          case 'month':
            duration = Duration(days: durationValue * 30);
            break;
          default:
            duration = const Duration(days: 1);
        }

        final expiry = createdAt.add(duration);
        return expiry.isAfter(now);
      }).toList();

      if (mounted) {
        setState(() {
          alerts = List<Map<String, dynamic>>.from(validAlerts);
          loadingAlerts = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load alerts: $e');
      if (mounted) {
        setState(() {
          loadingAlerts = false;
        });
      }
    }
  }

  Future<void> loadTodos() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) return;

      final response = await Supabase.instance.client
          .from('todos')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          tasks = response.map<Task>((task) => Task.fromMap(task)).toList();
        });
      }
    } catch (e) {
      debugPrint('Failed to load todos: $e');
    }
  }

  Future<void> _fetchUnreadCounts() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
     // 1. Unread Direct Messages
      final msgRes = await Supabase.instance.client
          .from('direct_messages')
          .select('id')
          .eq('receiver_id', user.id)
          .eq('is_read', false);

      // 2. Unread Notifications (excluding chat messages to avoid double counting)
      final sysRes = await Supabase.instance.client
          .from('notifications')
          .select('id, type')
          .eq('user_id', user.id)
          .eq('is_read', false);

      if (mounted) {
        setState(() {
          unreadMessages = msgRes.length;
          
          // Filter out chat messages for system badges
          final nonMessageNotifications = sysRes.where((n) => n['type'] != 'new_message').toList();

          // Red dot on bell (Everything except messages)
          unreadSystemNotifications = nonMessageNotifications.length;

          // Split counts by functional area
          unreadReportsCount = nonMessageNotifications.where((n) {
            final t = (n['type'] ?? '').toString().toLowerCase();
            return t == 'report_warning' ||
                t == 'test_result' ||
                t == 'warning' ||
                t == 'result';
          }).length;

          unreadHomeworkCount =
              nonMessageNotifications.where((n) => n['type'] == 'homework_uploaded').length;
          unreadAchievementsCount =
              nonMessageNotifications.where((n) => n['type'] == 'certificate').length;
        });
      }
    } catch (e) {
      debugPrint('Error fetching counts: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadGreeting();
    loadAlerts();
    loadTodos();

    alertChannel = Supabase.instance.client
        .channel('alerts-channel')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'alerts',
          callback: (payload) async {
            await loadAlerts();
          },
        )
        .subscribe();

    todoChannel = Supabase.instance.client
        .channel('todos-channel')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'todos',
          callback: (payload) async {
            await loadTodos();
          },
        )
        .subscribe();

    _fetchUnreadCounts();

    notificationBadgeChannel = Supabase.instance.client
        .channel('badges-channel')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'direct_messages',
          callback: (payload) => _fetchUnreadCounts(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'friendships',
          callback: (payload) => _fetchUnreadCounts(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          callback: (payload) => _fetchUnreadCounts(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    alertChannel?.unsubscribe();
    todoChannel?.unsubscribe();
    notificationBadgeChannel?.unsubscribe();
    alertController.dispose();
    super.dispose();
  }

  void showAddTaskDialog() {
    final titleController = TextEditingController();
    final dueController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final Color dialogBg = Theme.of(context).cardColor;
            final Color textColor = isDark ? Colors.white : Colors.black;
            final Color dynamicAccent =
                isDark ? const Color(0xFF2D3748) : accentColor;

            return AlertDialog(
              backgroundColor: dialogBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                'Add Task',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: textColor,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Task Title',
                      hintStyle:
                          TextStyle(fontSize: 13, color: isDark ? Colors.white38 : Colors.grey),
                      filled: true,
                      fillColor: dynamicAccent,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: dueController,
                    readOnly: true,
                    style: TextStyle(color: textColor),
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2100),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: ColorScheme.light(
                                primary: primaryColor,
                                onPrimary: Colors.white,
                                onSurface: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) {
                        setDialogState(() {
                          dueController.text =
                              DateFormat('dd MMM').format(picked);
                        });
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Select Due Date',
                      hintStyle:
                          TextStyle(fontSize: 13, color: isDark ? Colors.white38 : Colors.grey),
                      prefixIcon: Icon(Icons.calendar_today,
                          size: 16, color: primaryColor),
                      filled: true,
                      fillColor: dynamicAccent,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    'Cancel',
                    style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black54),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final user = Supabase.instance.client.auth.currentUser;

                    if (user == null) return;

                    if (titleController.text.isEmpty ||
                        dueController.text.isEmpty) {
                      return;
                    }

                    await Supabase.instance.client.from('todos').insert({
                      'user_id': user.id,
                      'title': titleController.text,
                      'due_date': dueController.text,
                      'completed': false,
                    });

                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text(
                    'Add',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget dashboardButton(
    IconData icon,
    String title, {
    VoidCallback? onTap,
    int? badgeCount,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardColor = Theme.of(context).cardColor;
    final Color dynamicAccent = isDark ? const Color(0xFF2D3748) : accentColor;
    final Color textColor = isDark ? Colors.white : Colors.black;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: dynamicAccent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
          if (badgeCount != null && badgeCount > 0)
            Positioned(
              right: -5,
              top: -5,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.redAccent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badgeCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget navItem(
    IconData icon,
    int index,
  ) {
    final bool active = selectedIndex == index;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          icon,
          size: 24,
          color:
              active ? Colors.white : (isDark ? Colors.white54 : Colors.black54),
        ),
      ),
    );
  }

  Widget homeScreen() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardColor = Theme.of(context).cardColor;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color subTextColor = isDark ? Colors.white70 : Colors.grey.shade700;
    final Color dynamicAccent = isDark ? const Color(0xFF2D3748) : accentColor;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 16,
          right: 16,
          top: 8,
          bottom: 90,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _greetingText,
              style: TextStyle(
                color: subTextColor,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            if (!loadingAlerts && alerts.isNotEmpty) ...[
              SizedBox(
                height: 120,
                child: PageView.builder(
                  controller: alertController,
                  itemCount: alerts.length,
                  onPageChanged: (index) {
                    setState(() {
                      currentAlert = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final alert = alerts[index];

                    return Container(
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF5B4CF0),
                            Color(0xFF4338F2),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.18),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              alert['title'] ?? '',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              alert['subtitle'] ?? '',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  alerts.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 7,
                    width: currentAlert == index ? 18 : 7,
                    decoration: BoxDecoration(
                      color: currentAlert == index
                          ? primaryColor
                          : (isDark
                              ? Colors.grey.shade700
                              : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            Text(
              'Quick Access',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  dashboardButton(
                    Icons.calendar_month_rounded,
                    'Attendance',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AttendancePage(),
                        ),
                      );
                    },
                  ),
                  dashboardButton(
                    Icons.menu_book_rounded,
                    'H.W',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HomeworkPage(),
                        ),
                      );
                    },
                    badgeCount:
                        unreadHomeworkCount > 0 ? unreadHomeworkCount : null,
                  ),
                  dashboardButton(
                    Icons.people_rounded,
                    'Community',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CommunityPage(),
                        ),
                      );
                    },
                    badgeCount: unreadMessages > 0 ? unreadMessages : null,
                  ),
                  dashboardButton(
                    Icons.workspace_premium_rounded,
                    'Achievements',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CertificatePage(),
                        ),
                      );
                    },
                    badgeCount: unreadAchievementsCount > 0
                        ? unreadAchievementsCount
                        : null,
                  ),
                  dashboardButton(
                    Icons.bar_chart_rounded,
                    'Reports',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ReportsSection(),
                        ),
                      );
                    },
                    badgeCount:
                        unreadReportsCount > 0 ? unreadReportsCount : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'To-Do List',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: dynamicAccent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${tasks.length} Tasks',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListView.builder(
              itemCount: tasks.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final task = tasks[index];
                final String todayStr =
                    DateFormat('dd MMM').format(DateTime.now());
                final bool isDueToday =
                    task.dueDate == todayStr && !task.completed;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: isDueToday
                        ? Border.all(color: Colors.red.shade300, width: 1.5)
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Transform.scale(
                        scale: 0.85,
                        child: Checkbox(
                          activeColor: primaryColor,
                          value: task.completed,
                          onChanged: (value) async {
                            await Supabase.instance.client
                                .from('todos')
                                .update({
                                  'completed': value,
                                })
                                .eq('id', task.id);
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                decoration: task.completed
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                color: isDueToday
                                    ? Colors.red.shade700
                                    : textColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isDueToday
                                  ? 'Due Today!'
                                  : 'Due: ${task.dueDate}',
                              style: TextStyle(
                                color: isDueToday ? Colors.red : subTextColor,
                                fontSize: 11,
                                fontWeight: isDueToday
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          await Supabase.instance.client
                              .from('todos')
                              .delete()
                              .eq('id', task.id);
                        },
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Colors.red.shade400,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = Theme.of(context).scaffoldBackgroundColor;
    final Color cardColor = Theme.of(context).cardColor;
    final Color textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: bgColor,
      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton.extended(
              backgroundColor: primaryColor,
              elevation: 6,
              onPressed: showAddTaskDialog,
              icon: const Icon(
                Icons.add,
                color: Colors.white,
                size: 18,
              ),
              label: const Text(
                'Add Task',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: Row(
          children: [
            Image.asset(
              'assets/logo.png',
              height: 32,
            ),
            const SizedBox(width: 8),
            Text(
              'LOTUS',
              style: TextStyle(
                color: textColor,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationPage(),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.notifications_none_rounded,
                    color: textColor,
                    size: 20,
                  ),
                ),
              ),
              if (unreadSystemNotifications > 0)
                Positioned(
                  right: 18,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 10,
                      minHeight: 10,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.all(18),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            navItem(Icons.home_rounded, 0),
            navItem(Icons.calendar_month_rounded, 1),
            navItem(Icons.person_outline_rounded, 2),
          ],
        ),
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: [
          homeScreen(),
          const CalendarPage(),
          const ProfilePage(),
        ],
      ),
    );
  }
}
