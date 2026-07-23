import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Pantalla que lista todas las obras/proyectos del usuario.
///
/// Permite buscar por nombre, ver detalles, editar y eliminar obras.
class WorkListScreen extends StatefulWidget {
  const WorkListScreen({super.key});

  @override
  State<WorkListScreen> createState() => _WorkListScreenState();
}

class _WorkListScreenState extends State<WorkListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  String _searchQuery = '';
  List<Work> _works = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWorks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWorks() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final works = await _dbService.getWorksList();
      if (mounted) {
        setState(() {
          _works = works;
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

  Future<void> _onCreatePressed() async {
    final canCreate = await _dbService.canCreateWork();
    if (!mounted) return;
    if (!canCreate) {
      final profile = await _dbService.getProfile();
      if (!mounted) return;
      await showLimitReachedDialog(
        context,
        resourceName: 'obra',
        resourceNamePlural: 'obras',
        limit: profile?.worksLimit ?? 0,
      );
      return;
    }
    context.push('/works/new');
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
              'Obras y Proyectos',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Gestiona tus proyectos y visitas técnicas.',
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
                final worksLimit = profile?.worksLimit ?? 0;
                return _ProBanner(
                  feature: 'Obras y Proyectos',
                  limit: '$worksLimit obras',
                  onTap: () => context.push('/plans'),
                );
              },
            ),
            if (!(_dbService.profileNotifier.value?.isPaid ?? false)) const SizedBox(height: 16),
            // Buscador
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre...',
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
                onRefresh: _loadWorks,
                child: _isLoading
                    ? _buildSkeletonLoader()
                    : _error != null
                        ? AppEmptyState(
                            icon: BootstrapIcons.exclamation_triangle,
                            title: 'Error al cargar datos',
                            subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
                          )
                        : _buildWorkList(dateFormat),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ValueListenableBuilder<CompanyProfile?>(
        valueListenable: _dbService.profileNotifier,
        builder: (context, profile, _) {
          final isPaid = profile?.isPaid ?? false;
          final worksLimit = profile?.worksLimit ?? 0;
          return Tooltip(
            message: isPaid ? 'Nueva Obra' : 'Nueva Obra ($worksLimit gratis)',
            child: FloatingActionButton(
              heroTag: 'work_list',
              onPressed: _onCreatePressed,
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

  Widget _buildWorkList(DateFormat dateFormat) {
    var works = _works;

    if (_searchQuery.isNotEmpty) {
      works = works.where((w) => w.name.toLowerCase().contains(_searchQuery)).toList();
    }

    if (works.isEmpty) {
      return AppEmptyState(
        icon: _searchQuery.isNotEmpty ? BootstrapIcons.search : BootstrapIcons.building,
        title: _searchQuery.isNotEmpty ? 'Sin resultados' : 'No hay obras',
        subtitle: _searchQuery.isNotEmpty
            ? 'No encontramos coincidencias para "$_searchQuery".'
            : 'Comienza registrando tu primera obra o proyecto.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 4, bottom: 96),
      physics: const BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final work = works[index];
        return _WorkTile(
          work: work,
          dateFormat: dateFormat,
          onTap: () => context.push('/works/${work.id}', extra: work),
          onEdit: () => context.push('/works/${work.id}/edit', extra: work),
          onDelete: () => _confirmDelete(context, work),
        ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
      },
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: works.length,
    );
  }

  Future<void> _confirmDelete(BuildContext context, Work work) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar obra'),
        content: Text('¿Eliminar "${work.name}"? Esta acción no se puede deshacer.'),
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
        await _dbService.deleteWork(work.id!);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Obra eliminada'), backgroundColor: Theme.of(context).colorScheme.primary),
          );
          await _loadWorks();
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

class _WorkTile extends StatelessWidget {
  final Work work;
  final DateFormat dateFormat;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _WorkTile({
    required this.work,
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
          child: const Icon(BootstrapIcons.building),
        ),
        title: Text(
          work.name,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            if (work.address != null && work.address!.isNotEmpty)
              Text(
                work.address!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            Text(
              dateFormat.format(work.createdAt),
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
  final String feature;
  final String limit;
  final VoidCallback onTap;

  const _ProBanner({
    required this.feature,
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
                          text: '$feature · ',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                            fontSize: 13,
                          ),
                        ),
                        TextSpan(
                          text: 'Requiere Pro',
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
