import 'dart:async';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/screens/product_form_screen.dart';
import 'package:cotizapp/src/services/connectivity_service.dart';
import 'package:cotizapp/src/services/offline_cache_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

/// Pantalla de seleccion de producto para agregar a una cotizacion.
///
/// Muestra el catalogo de productos registrados y permite seleccionar uno
/// o crear uno nuevo directamente desde esta pantalla.
/// En modo offline, lee los datos desde el cache local.
class ProductSelectionScreen extends StatefulWidget {
  const ProductSelectionScreen({super.key});

  @override
  State<ProductSelectionScreen> createState() => _ProductSelectionScreenState();
}

class _ProductSelectionScreenState extends State<ProductSelectionScreen> {
  final _dbService = SupabaseDatabaseService();
  final _cache = OfflineCacheService();
  final _connectivity = ConnectivityService();
  StreamSubscription<List<Product>>? _cacheSubscription;

  late final NumberFormat _currencyFormatter;

  @override
  void initState() {
    super.initState();
    _currencyFormatter = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
      customPattern: '\$#,##0',
    );
    _startCacheUpdater();
  }

  @override
  void dispose() {
    _cacheSubscription?.cancel();
    super.dispose();
  }

  void _startCacheUpdater() {
    if (!_connectivity.isOnline) return;
    _cacheSubscription = _dbService.getProducts().listen((products) {
      if (products.isNotEmpty) {
        _cache.saveProducts(products);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOffline = !_connectivity.isOnline;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Seleccionar Producto'),
        bottom: isOffline
            ? PreferredSize(
                preferredSize: const Size.fromHeight(32),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  color: Colors.orange.withValues(alpha: 0.15),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(BootstrapIcons.wifi_off, size: 14, color: Colors.orange),
                      SizedBox(width: 6),
                      Text(
                        'Modo offline — datos en cache',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
      body: ModernBackground(
        padding: const EdgeInsets.fromLTRB(16, 100, 16, 80),
        child: isOffline ? _buildOfflineList() : _buildOnlineList(),
      ),
      floatingActionButton: Tooltip(
        message: 'Nuevo Producto',
        child: FloatingActionButton(
          heroTag: 'product_selection',
          onPressed: isOffline
              ? null
              : () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (context) => const ProductFormScreen()),
                  );
                },
          backgroundColor: isOffline
              ? Colors.grey
              : Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          child: const Icon(BootstrapIcons.box_seam_fill),
        ),
      ).animate().scale(delay: 400.ms, curve: Curves.easeOutBack),
    );
  }

  Widget _buildOnlineList() {
    return StreamBuilder<List<Product>>(
      stream: _dbService.getProducts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildSkeletonLoader(context);
        }
        if (snapshot.hasError) {
          return _EmptyState(
            icon: BootstrapIcons.exclamation_triangle,
            message: 'No pudimos cargar los productos.',
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _EmptyState(
            icon: BootstrapIcons.box_seam,
            message: 'Aun no tienes productos registrados.',
            actionLabel: 'Crear Producto',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProductFormScreen()),
            ),
          );
        }

        final products = snapshot.data!;
        return _buildProductList(products);
      },
    );
  }

  Widget _buildOfflineList() {
    final products = _cache.getProducts();
    if (products.isEmpty) {
      return const _EmptyState(
        icon: BootstrapIcons.wifi_off,
        message: 'No hay productos en cache.\nConectate a internet para cargarlos.',
      );
    }
    return _buildProductList(products);
  }

  Widget _buildProductList(List<Product> products) {
    return ListView.separated(
      itemCount: products.length,
      padding: EdgeInsets.zero,
      physics: const BouncingScrollPhysics(),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final product = products[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              foregroundColor: Theme.of(context).colorScheme.primary,
              child: const Icon(BootstrapIcons.box_fill),
            ),
            title: Text(
              product.description,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              _currencyFormatter.format(product.priceWithVat),
              style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(BootstrapIcons.chevron_right, size: 16),
            onTap: () => Navigator.of(context).pop(product),
          ),
        ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
      },
    );
  }

  Widget _buildSkeletonLoader(BuildContext context) {
    return ListView.builder(
      itemCount: 8,
      itemBuilder: (_, index) => Container(
        height: 70,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(
        duration: 1500.ms,
        color: Theme.of(context).colorScheme.surfaceContainerHighest);
  }
}

/// Widget de estado vacio para la pantalla de seleccion de producto.
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 80,
                width: 80,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(24),
                ),
                child:
                    Icon(icon, color: Theme.of(context).colorScheme.primary, size: 36),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          )
          .animate()
          .fadeIn(duration: 300.ms)
          .scale(begin: const Offset(0.94, 0.94)),
    );
  }
}
