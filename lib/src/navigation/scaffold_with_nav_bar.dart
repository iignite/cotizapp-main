import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/services/supabase_auth_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/global_search.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Scaffold con navegacion responsive.
///
/// En pantallas estrechas (<600px) usa NavigationBar inferior.
/// En tablets (>=600px) usa NavigationRail lateral.
class ScaffoldWithNavBar extends StatefulWidget {
  final Widget child;

  const ScaffoldWithNavBar({super.key, required this.child});

  @override
  State<ScaffoldWithNavBar> createState() => _ScaffoldWithNavBarState();
}

class _ScaffoldWithNavBarState extends State<ScaffoldWithNavBar> {
  CompanyProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await SupabaseDatabaseService().getProfile();
    if (mounted) {
      setState(() => _profile = profile);
    }
  }

  bool get _isFree => _profile?.isFree ?? true;

  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/quotes')) return 1;
    if (location.startsWith('/works')) return 2;
    if (location.startsWith('/clients')) return 3;
    if (location.startsWith('/products')) return 4;
    if (location.startsWith('/billing')) return 5;
    if (location.startsWith('/profile')) return 6;
    return 0;
  }

  String _getTitle(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/home')) return 'Dashboard';
    if (location.startsWith('/quotes')) return 'Cotización';
    if (location.startsWith('/works')) return 'Obras';
    if (location.startsWith('/clients')) return 'Clientes';
    if (location.startsWith('/products')) return 'Productos';
    if (location.startsWith('/billing')) return 'Facturación';
    if (location.startsWith('/profile')) return 'Mi Perfil';
    return 'Cotizapp';
  }

  void _onItemTapped(BuildContext context, int index) {
    if (index == 5 && _isFree) {
      _showBillingLocked(context);
      return;
    }
    switch (index) {
      case 0: context.go('/home'); break;
      case 1: context.go('/quotes'); break;
      case 2: context.go('/works'); break;
      case 3: context.go('/clients'); break;
      case 4: context.go('/products'); break;
      case 5: context.go('/billing'); break;
      case 6: context.go('/profile'); break;
    }
  }

  void _showBillingLocked(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Función Pro'),
        content: const Text(
          'La facturación electrónica está disponible en el Plan Pro o Enterprise.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              context.push('/plans');
            },
            child: const Text('Ver planes'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context) {
    final actions = <Widget>[];

    // Botón de búsqueda global
    actions.add(
      IconButton(
        icon: const Icon(BootstrapIcons.search),
        tooltip: 'Buscar',
        onPressed: () => showGlobalSearch(context),
      ),
    );

    actions.add(
      StreamBuilder<int>(
        stream: SupabaseDatabaseService().getNotifications(onlyUnread: true).map((list) => list.length),
        builder: (context, snapshot) {
          final unreadCount = snapshot.data ?? 0;
          final colorScheme = Theme.of(context).colorScheme;
          return Stack(
            children: [
              IconButton(
                icon: const Icon(BootstrapIcons.bell),
                tooltip: 'Recordatorios',
                onPressed: () => context.push('/notifications'),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colorScheme.error,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      unreadCount > 9 ? '9+' : '$unreadCount',
                      style: TextStyle(
                        color: colorScheme.onError,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
    actions.add(
      IconButton(
        icon: const Icon(BootstrapIcons.box_arrow_right),
        tooltip: 'Cerrar sesión',
        onPressed: () => SupabaseAuthService().signOut(),
      ),
    );
    actions.add(const SizedBox(width: 8));
    return actions;
  }

  List<NavigationDestination> _destinations(ColorScheme cs) => [
    NavigationDestination(
      icon: Icon(BootstrapIcons.grid, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.grid_fill, color: cs.primary, size: 22),
      label: 'Inicio',
    ),
    NavigationDestination(
      icon: Icon(BootstrapIcons.file_earmark_text, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.file_earmark_text_fill, color: cs.primary, size: 22),
      label: 'Cotiz',
    ),
    NavigationDestination(
      icon: Icon(BootstrapIcons.building, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.building_fill, color: cs.primary, size: 22),
      label: 'Obras',
    ),
    NavigationDestination(
      icon: Icon(BootstrapIcons.people, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.people_fill, color: cs.primary, size: 22),
      label: 'Clientes',
    ),
    NavigationDestination(
      icon: Icon(BootstrapIcons.box_seam, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.box_seam_fill, color: cs.primary, size: 22),
      label: 'Productos',
    ),
    NavigationDestination(
      icon: Icon(BootstrapIcons.receipt,
          color: _isFree ? cs.outline : cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.receipt_cutoff,
          color: _isFree ? cs.outline : cs.primary, size: 22),
      label: 'Factur',
    ),
    NavigationDestination(
      icon: Icon(BootstrapIcons.person, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.person_fill, color: cs.primary, size: 22),
      label: 'Perfil',
    ),
  ];

  List<NavigationRailDestination> _railDestinations(ColorScheme cs) => [
    NavigationRailDestination(
      icon: Icon(BootstrapIcons.grid, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.grid_fill, color: cs.primary, size: 22),
      label: const Text('Inicio'),
    ),
    NavigationRailDestination(
      icon: Icon(BootstrapIcons.file_earmark_text, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.file_earmark_text_fill, color: cs.primary, size: 22),
      label: const Text('Cotización'),
    ),
    NavigationRailDestination(
      icon: Icon(BootstrapIcons.building, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.building_fill, color: cs.primary, size: 22),
      label: const Text('Obras'),
    ),
    NavigationRailDestination(
      icon: Icon(BootstrapIcons.people, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.people_fill, color: cs.primary, size: 22),
      label: const Text('Clientes'),
    ),
    NavigationRailDestination(
      icon: Icon(BootstrapIcons.box_seam, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.box_seam_fill, color: cs.primary, size: 22),
      label: const Text('Productos'),
    ),
    NavigationRailDestination(
      icon: Icon(BootstrapIcons.receipt,
          color: _isFree ? cs.outline : cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.receipt_cutoff,
          color: _isFree ? cs.outline : cs.primary, size: 22),
      label: const Text('Facturación'),
    ),
    NavigationRailDestination(
      icon: Icon(BootstrapIcons.person, color: cs.onSurfaceVariant, size: 22),
      selectedIcon: Icon(BootstrapIcons.person_fill, color: cs.primary, size: 22),
      label: const Text('Perfil'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bgColor = cs.surface;
    final borderColor = cs.outlineVariant;
    final width = MediaQuery.of(context).size.width;
    final isTablet = width >= 600;
    final selectedIndex = _calculateSelectedIndex(context);

    if (isTablet) {
      // Tableta: NavigationRail lateral
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Text(
            _getTitle(context),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          scrolledUnderElevation: 0,
          backgroundColor: bgColor,
          surfaceTintColor: Colors.transparent,
          actions: _buildActions(context),
        ),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) => _onItemTapped(context, index),
              backgroundColor: bgColor,
              indicatorColor: cs.primaryContainer,
              labelType: NavigationRailLabelType.all,
              destinations: _railDestinations(cs),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    // Móvil: NavigationBar inferior
    return Scaffold(
      extendBody: false,
      appBar: AppBar(
        titleSpacing: 20,
        title: Text(
          _getTitle(context),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        scrolledUnderElevation: 0,
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        actions: _buildActions(context),
      ),
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: borderColor, width: 1)),
        ),
        child: NavigationBar(
          elevation: 0,
          backgroundColor: bgColor,
          surfaceTintColor: Colors.transparent,
          indicatorColor: cs.primaryContainer,
          height: 72,
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _onItemTapped(context, index),
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          destinations: _destinations(cs),
        ),
      ),
    );
  }
}
