import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final data = await supabase
          .from('notifications')
          .select('*, sender:profiles!notifications_created_by_fkey(username, full_name, profile_image)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          notifications = List<Map<String, dynamic>>.from(data);
          isLoading = false;
        });
      }

      // Mark as read
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);

    } catch (e) {
      debugPrint('Error fetching notifications: $e');
      if (mounted) setState(() => isLoading = false);
    }
  }

  String _getEmoji(String type) {
    switch (type.toLowerCase()) {
      case 'warning':
      case 'report_warning':
      case 'alert':
        return '⚠️';
      case 'homework':
      case 'homework_uploaded':
        return '📚';
      case 'certificate':
        return '🏆';
      case 'test_result':
      case 'result':
        return '📝';
      case 'announcement':
        return '📢';
      case 'event':
        return '🎉';
      case 'payment':
        return '💳';
      case 'attendance':
        return '📅';
      default:
        return '🔔';
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'warning':
      case 'report_warning':
        return Colors.redAccent;
      case 'test_result':
      case 'certificate':
        return Colors.green;
      case 'message':
      case 'friend_request':
        return const Color(0xFF5B4CF0);
      default:
        return const Color(0xFF4F46E5);
    }
  }

  Map<String, List<Map<String, dynamic>>> _groupNotifications() {
    Map<String, List<Map<String, dynamic>>> grouped = {
      'Today': [],
      'Yesterday': [],
      'Earlier': [],
    };

    final now = DateTime.now();

    for (var item in notifications) {
      final date = DateTime.tryParse(item['created_at'] ?? '');
      if (date == null) continue;

      final diff = DateTime(now.year, now.month, now.day).difference(DateTime(date.year, date.month, date.day)).inDays;

      if (diff == 0) {
        grouped['Today']!.add(item);
      } else if (diff == 1) {
        grouped['Yesterday']!.add(item);
      } else {
        grouped['Earlier']!.add(item);
      }
    }
    return grouped;
  }

  Widget _buildNotificationTile(Map<String, dynamic> item) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String type = (item['type'] ?? '').toString().toLowerCase();
    final bool isRead = item['is_read'] ?? true;
    
    final sender = item['sender'] as Map<String, dynamic>?;
    final String username = sender?['username'] ?? item['title'] ?? 'LOTUS';
    final String subtitle = item['subtitle'] ?? '';
    final String? profileImage = sender?['profile_image'];

    final DateTime date = DateTime.tryParse(item['created_at'] ?? '') ?? DateTime.now();
    final typeColor = _getTypeColor(type);

    Widget leading;
    if (type == 'message' || type == 'friend_request' || type == 'new_message') {
      leading = CircleAvatar(
        radius: 28,
        backgroundColor: typeColor.withValues(alpha: 0.1),
        backgroundImage: (profileImage != null && profileImage.isNotEmpty) 
            ? NetworkImage(profileImage) 
            : null,
        child: (profileImage == null || profileImage.isEmpty)
            ? Text(
                username.isNotEmpty ? username[0].toUpperCase() : '?',
                style: TextStyle(color: typeColor, fontWeight: FontWeight.bold, fontSize: 20),
              )
            : null,
      );
    } else {
      leading = Container(
        height: 56,
        width: 56,
        decoration: BoxDecoration(
          color: typeColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.center,
        child: Text(_getEmoji(type), style: const TextStyle(fontSize: 28)),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: isRead ? null : Border.all(color: typeColor.withValues(alpha: 0.4), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: username,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      TextSpan(
                        text: " $subtitle",
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('hh:mm a').format(date),
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (!isRead)
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: typeColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: typeColor.withValues(alpha: 0.4), blurRadius: 6),
                ],
              ),
            ),
          if (type == 'friend_request')
             const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FF);
    final grouped = _groupNotifications();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        toolbarHeight: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : Colors.black, size: 22),
          ),
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text(
                        "No notifications yet",
                        style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchNotifications,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    children: [
                      if (grouped['Today']!.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(bottom: 18, top: 10),
                          child: Text('Today', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        ),
                        ...grouped['Today']!.map(_buildNotificationTile),
                      ],
                      if (grouped['Yesterday']!.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(bottom: 18, top: 10),
                          child: Text('Yesterday', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        ),
                        ...grouped['Yesterday']!.map(_buildNotificationTile),
                      ],
                      if (grouped['Earlier']!.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(bottom: 18, top: 10),
                          child: Text('Earlier', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        ),
                        ...grouped['Earlier']!.map(_buildNotificationTile),
                      ],
                    ],
                  ),
                ),
    );
  }
}
