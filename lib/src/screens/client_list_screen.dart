import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Pantalla que muestra la lista de clientes con buscador, editar y eliminar.
class ClientListScreen extends StatefulWidget {
  const ClientListScreen({super.key});

  @override
  State<ClientListScreen> createState() => _ClientListScreenState();
}

class _ClientListScreenState extends State<ClientListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  String _searchQuery = '';
  List<Client> _clients = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadClients() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final clients = await _dbService.getClientsList();
      if (mounted) {
        setState(() {
          _clients = clients;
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
    final canCreate = await _dbService.canCreateClient();
    if (!mounted) return;
    if (!canCreate) {
      final profile = await _dbService.getProfile();
      if (!mounted) return;
      await showLimitReachedDialog(
        context,
        resourceName: 'cliente',
        resourceNamePlural: 'clientes',
        limit: profile?.clientsLimit ?? 10,
      );
      return;
    }
    final result = await context.push('/clients/new');
    if (result == true && mounted) {
      await _loadClients();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ModernBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Clientes',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Gestiona tu cartera de clientes y mantén su información al día.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
            // Buscador
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o RUT...',
                prefixIcon: const Icon(BootstrapIcons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(BootstrapIcons.x_circle, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase().trim()),
            ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1),
            const SizedBox(height: 20),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadClients,
                child: _isLoading
                    ? _buildSkeletonLoader()
                    : _error != null
                        ? AppEmptyState(
                            icon: BootstrapIcons.exclamation_triangle,
                            title: 'Error al cargar clientes',
                            subtitle: 'Revisa tu conexión e intenta de nuevo.',
                          )
                        : _buildClientList(),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Tooltip(
        message: 'Nuevo Cliente',
        child: FloatingActionButton(
          heroTag: 'client_list',
          onPressed: _onCreatePressed,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          child: const Icon(BootstrapIcons.person_plus_fill),
        ),
      ).animate().scale(delay: 500.ms, curve: Curves.easeOutBack),
    );
  }

  Widget _buildSkeletonLoader() {
    return ListView.builder(
      itemCount: 6,
      itemBuilder: (context, index) => Container(
        height: 80,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: Theme.of(context).colorScheme.surfaceContainerHighest);
  }

  Widget _buildClientList() {
    var clients = _clients;

    if (_searchQuery.isNotEmpty) {
      clients = clients.where((client) {
        final name = client.name.toLowerCase();
        final rut = (client.rut ?? '').toLowerCase();
        return name.contains(_searchQuery) || rut.contains(_searchQuery);
      }).toList();
    }

    if (clients.isEmpty) {
      return AppEmptyState(
        icon: _searchQuery.isNotEmpty ? BootstrapIcons.search : BootstrapIcons.person_plus,
        title: _searchQuery.isNotEmpty ? 'Sin resultados' : 'Sin clientes aún',
        subtitle: _searchQuery.isNotEmpty
            ? 'No encontramos clientes para "$_searchQuery".'
            : 'Comienza agregando tu primer cliente para emitir cotizaciones.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 4, bottom: 96),
      physics: const BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final client = clients[index];
        return _ClientTile(
          client: client,
          onEdit: () async {
            final result = await context.push('/clients/${client.id}', extra: client);
            if (result == true && mounted) {
              await _loadClients();
            }
          },
          onDelete: () => _confirmDelete(context, _dbService, client),
        ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
      },
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: clients.length,
    );
  }

  /// Muestra un diálogo de confirmación antes de eliminar un cliente.
  Future<void> _confirmDelete(
    BuildContext context,
    SupabaseDatabaseService service,
    Client client,
  ) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Theme.of(context).colorScheme.surfaceTint,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 64,
                width: 64,
                decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  BootstrapIcons.trash,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Eliminar cliente',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '¿Seguro que deseas eliminar a ${client.name}? Esta acción no se puede deshacer.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        side: BorderSide(color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Cancelar', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await service.deleteClient(client.id!);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          await _loadClients();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Eliminar', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Widget que representa un cliente individual en la lista.
class _ClientTile extends StatelessWidget {
  final Client client;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ClientTile({
    required this.client,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () => context.push('/clients/${client.id}/detail'),
        leading: Hero(
          tag: 'client_avatar_${client.id}',
          child: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
            foregroundColor: Theme.of(context).colorScheme.primary,
            child: const Icon(BootstrapIcons.person_fill),
          ),
        ),
        title: Text(
          client.name,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          client.rut ?? 'Sin RUT',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(BootstrapIcons.three_dots_vertical),
          onSelected: (value) {
            if (value == 'edit') {
              onEdit();
            } else if (value == 'delete') {
              onDelete();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(value: 'edit', child: Text('Editar')),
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
