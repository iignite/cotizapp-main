import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/notification.dart' as app;
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

/// Pantalla que lista las notificaciones y recordatorios del usuario.
///
/// Permite ver, marcar como leídas y eliminar notificaciones programadas
/// desde bitácoras de mantenimiento o manualmente.
class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  bool _showOnlyUnread = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ModernBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recordatorios',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface,
                        letterSpacing: -0.5,
                      ),
                ),
                IconButton(
                  onPressed: () => _dbService.markAllNotificationsAsRead(),
                  icon: const Icon(BootstrapIcons.check2_all),
                  tooltip: 'Marcar todo como leído',
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Próximas visitas, seguimientos y recordatorios.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 16),
            // Filtro solo no leídas
            Row(
              children: [
                FilterChip(
                  label: const Text('Solo no leídas'),
                  selected: _showOnlyUnread,
                  onSelected: (value) => setState(() => _showOnlyUnread = value),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<List<app.Notification>>(
                stream: _dbService.getNotifications(onlyUnread: _showOnlyUnread),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _buildSkeletonLoader();
                  }

                  if (snapshot.hasError) {
                    return AppEmptyState(
                      icon: BootstrapIcons.exclamation_triangle,
                      title: 'Error al cargar notificaciones',
                      subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
                    );
                  }

                  final notifications = snapshot.data ?? [];

                  if (notifications.isEmpty) {
                    return AppEmptyState(
                      icon: BootstrapIcons.bell_slash,
                      title: _showOnlyUnread ? 'No hay notificaciones sin leer' : 'No hay recordatorios',
                      subtitle: 'Programa un recordatorio desde una bitácora de mantenimiento.',
                    );
                  }

                  final dateFormat = DateFormat.yMMMMd('es_CL');
                  final timeFormat = DateFormat.jm('es_CL');

                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: notifications.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      final isPast = notification.scheduledAt.isBefore(DateTime.now());

                      return Card(
                        color: notification.isRead
                            ? cs.surface
                            : cs.surfaceContainerHighest,
                        child: ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Color(notification.colorForType).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _getBootstrapIcon(notification.iconForType),
                              color: Color(notification.colorForType),
                              size: 20,
                            ),
                          ),
                          title: Text(
                            notification.title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
                                  decoration: isPast ? TextDecoration.lineThrough : null,
                                ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (notification.description != null && notification.description!.isNotEmpty)
                                Text(
                                  notification.description!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(BootstrapIcons.clock, size: 12, color: cs.onSurfaceVariant),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${dateFormat.format(notification.scheduledAt)} ${timeFormat.format(notification.scheduledAt)}',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: isPast ? cs.error : cs.onSurfaceVariant,
                                          fontWeight: isPast ? FontWeight.bold : FontWeight.normal,
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'read' && !notification.isRead) {
                                await _dbService.markNotificationAsRead(notification.id!);
                              } else if (value == 'delete') {
                                await _dbService.deleteNotification(notification.id!);
                              }
                            },
                            itemBuilder: (context) => [
                              if (!notification.isRead)
                                const PopupMenuItem(
                                  value: 'read',
                                  child: Row(
                                    children: [
                                      Icon(BootstrapIcons.check2, size: 18),
                                      SizedBox(width: 8),
                                      Text('Marcar como leído'),
                                    ],
                                  ),
                                ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(BootstrapIcons.trash, size: 18, color: Theme.of(context).colorScheme.error),
                                    SizedBox(width: 8),
                                    Text('Eliminar', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(delay: (index * 50).ms).slideY(begin: 0.05);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getBootstrapIcon(String name) {
    switch (name) {
      case 'alarm':
        return BootstrapIcons.alarm;
      case 'building':
        return BootstrapIcons.building;
      case 'file_earmark_text':
        return BootstrapIcons.file_earmark_text;
      case 'tools':
        return BootstrapIcons.tools;
      default:
        return BootstrapIcons.bell;
    }
  }

  Widget _buildSkeletonLoader() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Card(
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            title: Container(
              height: 14,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            subtitle: Container(
              height: 12,
              width: 120,
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        );
      },
    );
  }
}
