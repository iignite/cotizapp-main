import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Pantalla que muestra el catálogo de productos con buscador, editar y eliminar.
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  String _searchQuery = '';
  List<Product> _products = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final products = await _dbService.getProductsList();
      if (mounted) {
        setState(() {
          _products = products;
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
    final canCreate = await _dbService.canCreateProduct();
    if (!mounted) return;
    if (!canCreate) {
      final profile = await _dbService.getProfile();
      if (!mounted) return;
      await showLimitReachedDialog(
        context,
        resourceName: 'producto',
        resourceNamePlural: 'productos',
        limit: profile?.productsLimit ?? 15,
      );
      return;
    }
    final result = await context.push('/products/new');
    if (result == true && mounted) {
      await _loadProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final NumberFormat currencyFormatter = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
      customPattern: '\$#,##0',
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ModernBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Catálogo de Productos',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Administra tus productos y servicios para cotizar en segundos.',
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
                hintText: 'Buscar por descripción o código...',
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
                onRefresh: _loadProducts,
                child: _isLoading
                    ? _buildSkeletonLoader()
                    : _error != null
                        ? AppEmptyState(
                            icon: BootstrapIcons.exclamation_triangle,
                            title: 'Error al cargar catálogo',
                            subtitle: 'Revisa tu conexión e intenta de nuevo.',
                            actionLabel: 'Agregar producto',
                            onAction: () => context.push('/products/new'),
                          )
                        : _buildProductList(currencyFormatter),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Tooltip(
        message: 'Nuevo Producto',
        child: FloatingActionButton(
          heroTag: 'product_list',
          onPressed: _onCreatePressed,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          child: const Icon(BootstrapIcons.plus_circle_fill),
        ),
      ).animate().scale(delay: 500.ms, curve: Curves.easeOutBack),
    );
  }

  Widget _buildSkeletonLoader() {
    return ListView.builder(
      itemCount: 6,
      itemBuilder: (context, index) => Container(
        height: 90,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: Theme.of(context).colorScheme.surfaceContainerHighest);
  }

  Widget _buildProductList(NumberFormat currencyFormatter) {
    var products = _products;

    if (_searchQuery.isNotEmpty) {
      products = products.where((product) {
        final description = product.description.toLowerCase();
        final code = (product.code ?? '').toLowerCase();
        return description.contains(_searchQuery) || code.contains(_searchQuery);
      }).toList();
    }

    if (products.isEmpty) {
      return AppEmptyState(
        icon: _searchQuery.isNotEmpty ? BootstrapIcons.search : BootstrapIcons.box_seam_fill,
        title: _searchQuery.isNotEmpty ? 'Sin resultados' : 'Sin productos aún',
        subtitle: _searchQuery.isNotEmpty
            ? 'No encontramos productos para "$_searchQuery".'
            : 'Agrega productos para reutilizarlos en tus cotizaciones.',
        actionLabel: 'Agregar producto',
        onAction: () => context.push('/products/new'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 4, bottom: 96),
      physics: const BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final product = products[index];
        return _ProductTile(
          product: product,
          currencyFormatter: currencyFormatter,
          onEdit: () async {
            final result = await context.push('/products/${product.id}', extra: product);
            if (result == true && mounted) {
              await _loadProducts();
            }
          },
          onDelete: () => _confirmDelete(context, _dbService, product),
        ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
      },
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: products.length,
    );
  }

  /// Muestra un diálogo de confirmación antes de eliminar un producto.
  Future<void> _confirmDelete(
    BuildContext context,
    SupabaseDatabaseService service,
    Product product,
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
                'Eliminar producto',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '¿Eliminar ${product.description}? Esta acción no se puede deshacer.',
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
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await service.deleteProduct(product.id!);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          await _loadProducts();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Eliminar'),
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

/// Widget que representa un producto individual en la lista.
class _ProductTile extends StatelessWidget {
  final Product product;
  final NumberFormat currencyFormatter;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductTile({
    required this.product,
    required this.currencyFormatter,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () => onEdit(),
        leading: Hero(
          tag: 'product_avatar_${product.id}',
          child: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
            foregroundColor: Theme.of(context).colorScheme.primary,
            child: const Icon(BootstrapIcons.box),
          ),
        ),
        title: Text(
          product.description,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              currencyFormatter.format(product.priceWithVat),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Unidad: ${product.unitOfMeasure}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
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
