import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/maintenance_log.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Pantalla que lista las bitácoras de mantenimiento del usuario.
///
/// Si se proporciona [workId], muestra solo las bitácoras asociadas a esa obra.
class MaintenanceLogListScreen extends StatefulWidget {
  final String? workId;

  const MaintenanceLogListScreen({super.key, this.workId});

  @override
  State<MaintenanceLogListScreen> createState() => _MaintenanceLogListScreenState();
}

class _MaintenanceLogListScreenState extends State<MaintenanceLogListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  String _searchQuery = '';
  List<MaintenanceLog> _logs = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final logs = await _dbService.getMaintenanceLogsList(workId: widget.workId);
      if (mounted) {
        setState(() {
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateFormat = DateFormat.yMMMMd('es_CL');

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ModernBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bitácoras de Mantenimiento',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.workId != null
                  ? 'Registros asociados a esta obra.'
                  : 'Documenta visitas técnicas y mantenciones en terreno.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 24),
            // Banner Pro para usuarios Free
            ValueListenableBuilder<CompanyProfile?>(
              valueListenable: _dbService.profileNotifier,
              builder: (context, profile, _) {
                if (profile?.isPaid ?? false) return const SizedBox.shrink();
                final logsLimit = profile?.maintenanceLogsLimit ?? 0;
                return _ProBanner(
                  limit: '$logsLimit bitácoras',
                  onTap: () => context.push('/plans'),
                );
              },
            ),
            if (!(_dbService.profileNotifier.value?.isPaid ?? false)) const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por título o técnico...',
                prefixIcon: const Icon(BootstrapIcons.search, size: 20),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
            const SizedBox(height: 20),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadLogs,
                child: _isLoading
                    ? _buildSkeletonLoader()
                    : _error != null
                        ? AppEmptyState(
                            icon: BootstrapIcons.exclamation_triangle,
                            title: 'Error al cargar datos',
                            subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
                          )
                        : _buildLogList(dateFormat),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ValueListenableBuilder<CompanyProfile?>(
        valueListenable: _dbService.profileNotifier,
        builder: (context, profile, _) {
          final isPaid = profile?.isPaid ?? false;
          final logsLimit = profile?.maintenanceLogsLimit ?? 0;
          return Tooltip(
            message: isPaid ? 'Nueva Bitácora' : 'Nueva Bitácora ($logsLimit gratis)',
            child: FloatingActionButton(
              heroTag: 'maintenance_log_list',
              onPressed: () async {
                if (isPaid) {
                  if (!context.mounted) return;
                  context.push('/maintenance/new', extra: widget.workId);
                  return;
                }
                final canCreate = await _dbService.canCreateMaintenanceLog();
                if (!context.mounted) return;
                if (!canCreate) {
                  await showLimitReachedDialog(
                    context,
                    resourceName: 'bitácora',
                    resourceNamePlural: 'bitácoras',
                    limit: logsLimit,
                  );
                  return;
                }
                context.push('/maintenance/new', extra: widget.workId);
              },
              backgroundColor: cs.primary,
              foregroundColor: Colors.white,
              child: const Icon(BootstrapIcons.plus_lg),
            ),
          ).animate().scale(delay: 500.ms, curve: Curves.easeOutBack);
        },
      ),
    );
  }

  Widget _buildSkeletonLoader() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) => Container(
        height: 100,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: Theme.of(context).colorScheme.surfaceContainerHighest);
  }

  Widget _buildLogList(DateFormat dateFormat) {
    var logs = _logs;

    if (_searchQuery.isNotEmpty) {
      logs = logs.where((l) {
        final text = '${l.title} ${l.technicianName ?? ''}'.toLowerCase();
        return text.contains(_searchQuery);
      }).toList();
    }

    if (logs.isEmpty) {
      return AppEmptyState(
        icon: _searchQuery.isNotEmpty ? BootstrapIcons.search : BootstrapIcons.journal_bookmark_fill,
        title: _searchQuery.isNotEmpty ? 'Sin resultados' : 'No hay bitácoras',
        subtitle: _searchQuery.isNotEmpty
            ? 'No encontramos coincidencias para "$_searchQuery".'
            : 'Registra tu primera visita técnica o mantención.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 4, bottom: 96),
      physics: const BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final log = logs[index];
        return _LogTile(
          log: log,
          dateFormat: dateFormat,
          onTap: () => context.push('/maintenance/${log.id}', extra: log),
          onEdit: () => context.push('/maintenance/${log.id}/edit', extra: log),
          onDelete: () => _confirmDelete(context, log),
        ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
      },
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: logs.length,
    );
  }

  Future<void> _confirmDelete(BuildContext context, MaintenanceLog log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar bitácora'),
        content: Text('¿Eliminar "${log.title}"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _dbService.deleteMaintenanceLog(log.id!);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Bitácora eliminada'), backgroundColor: Theme.of(context).colorScheme.primary),
          );
          await _loadLogs();
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Theme.of(context).colorScheme.error),
          );
        }
      }
    }
  }
}

class _LogTile extends StatelessWidget {
  final MaintenanceLog log;
  final DateFormat dateFormat;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _LogTile({
    required this.log,
    required this.dateFormat,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: cs.primary.withValues(alpha: 0.12),
          foregroundColor: cs.primary,
          child: const Icon(BootstrapIcons.journal_check),
        ),
        title: Text(
          log.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            if (log.technicianName != null && log.technicianName!.isNotEmpty)
              Text(
                'Técnico: ${log.technicianName}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            Text(
              dateFormat.format(log.date),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(BootstrapIcons.three_dots_vertical, size: 20),
          onSelected: (value) {
            switch (value) {
              case 'edit':
                onEdit();
                break;
              case 'delete':
                onDelete();
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'edit', child: Text('Editar')),
            PopupMenuItem(
              value: 'delete',
              child: Text('Eliminar', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner informativo que indica que una funcionalidad requiere plan Pro.
///
/// Se muestra solo para usuarios Free y permite navegar a la pantalla de planes.
class _ProBanner extends StatelessWidget {
  final String limit;
  final VoidCallback onTap;

  const _ProBanner({
    required this.limit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              cs.primary.withValues(alpha: 0.15),
              cs.primary.withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(BootstrapIcons.gem, color: cs.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Bitácoras · ',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                            fontSize: 13,
                          ),
                        ),
                        TextSpan(
                          text: 'Plan Gratis',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Límite: $limit en plan Gratis',
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(BootstrapIcons.chevron_right, color: cs.onSurfaceVariant, size: 18),
          ],
        ),
      ),
    );
  }
}
