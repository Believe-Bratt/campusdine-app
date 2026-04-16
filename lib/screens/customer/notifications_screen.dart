import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/notification.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ApiService _apiService = ApiService();
  List<AppNotification> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiService.getNotifications();
      if (response.isSuccess && response.data != null) {
        setState(() {
          _notifications = (response.data!)
              .map((json) => AppNotification.fromJson(json as Map<String, dynamic>))
              .toList();
        });
      } else {
        // Fallback or empty
        _notifications = [];
      }
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      _notifications = [];
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Notifications', 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
        ),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadNotifications,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _notifications.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final note = _notifications[index];
                      return _buildNotificationItem(note, index);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('All caught up!', 
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)
          ),
          const SizedBox(height: 8),
          const Text('No new notifications for now'),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(AppNotification note, int index) {
    return Container(
      color: note.isRead ? Colors.transparent : Theme.of(context).primaryColor.withValues(alpha:0.03),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: note.isRead ? Colors.grey[100] : note.color.withValues(alpha:0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            note.icon,
            color: note.isRead ? Colors.grey : note.color,
            size: 24,
          ),
        ),
        title: Text(
          note.title,
          style: TextStyle(fontWeight: note.isRead ? FontWeight.w500 : FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(note.message, style: TextStyle(color: Colors.grey[700])),
            const SizedBox(height: 8),
            Text(
              DateFormat('MMM d, h:mm a').format(note.createdAt),
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ],
        ),
        trailing: !note.isRead 
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
              ),
            )
          : null,
        onTap: () async {
          if (!note.isRead) {
            await _apiService.markNotificationAsRead(note.id);
            _loadNotifications(); // Refresh to update UI
          }
        },
      ),
    ).animate().fadeIn(delay: (index * 100).ms).slideY(begin: 0.1, end: 0);
  }
}
