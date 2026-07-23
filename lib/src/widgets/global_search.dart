import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/theme/app_spacing.dart';
import 'package:cotizapp/src/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Muestra un diálogo de búsqueda global (Command Palette).
///
/// Permite buscar cotizaciones, clientes y productos desde cualquier pantalla.
/// Accesible mediante el botón de búsqueda en la barra de navegación.
Future<void> showGlobalSearch(BuildContext context) async {
  showSearch(
    context: context,
    delegate: _GlobalSearchDelegate(),
  );
}

class _GlobalSearchDelegate extends SearchDelegate<String> {
  final _dbService = SupabaseDatabaseService();
  List<Quote> _quotes = [];
  List<Client> _clients = [];
  List<Product> _products = [];
  bool _loaded = false;

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(BootstrapIcons.x_circle),
          onPressed: () {
            query = '';
            showResults(context);
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(BootstrapIcons.arrow_left),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildContent(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildContent(context);
  }

  Widget _buildContent(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (!_loaded) {
      _loadData();
      return const Center(child: CircularProgressIndicator());
    }

    final queryLower = query.toLowerCase();
    final filteredQuotes = queryLower.isEmpty
        ? _quotes.take(10).toList()
        : _quotes.where((q) {
            return q.clientName.toLowerCase().contains(queryLower) ||
                q.folio.toString().contains(queryLower);
          }).toList();

    final filteredClients = queryLower.isEmpty
        ? _clients.take(10).toList()
        : _clients.where((c) {
            return c.name.toLowerCase().contains(queryLower) ||
                (c.rut ?? '').toLowerCase().contains(queryLower);
          }).toList();

    final filteredProducts = queryLower.isEmpty
        ? _products.take(10).toList()
        : _products.where((p) {
            return p.description.toLowerCase().contains(queryLower) ||
                (p.code ?? '').toLowerCase().contains(queryLower);
          }).toList();

    if (queryLower.isEmpty &&
        filteredQuotes.isEmpty &&
        filteredClients.isEmpty &&
        filteredProducts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(BootstrapIcons.search, size: 48, color: cs.onSurfaceVariant),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Busca cotizaciones, clientes o productos',
              style: AppTextStyles.bodySecondary(context),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      children: [
        if (filteredQuotes.isNotEmpty) ...[
          _SectionHeader(title: 'Cotizaciones', count: filteredQuotes.length),
          ...filteredQuotes.map((q) => _QuoteResultTile(quote: q)),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (filteredClients.isNotEmpty) ...[
          _SectionHeader(title: 'Clientes', count: filteredClients.length),
          ...filteredClients.map((c) => _ClientResultTile(client: c)),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (filteredProducts.isNotEmpty) ...[
          _SectionHeader(title: 'Productos', count: filteredProducts.length),
          ...filteredProducts.map((p) => _ProductResultTile(product: p)),
        ],
      ],
    );
  }

  Future<void> _loadData() async {
    try {
      final quotes = await _dbService.getQuotesList();
      final clientsStream = _dbService.getClients();
      final productsStream = _dbService.getProducts();

      final clients = await clientsStream.first;
      final products = await productsStream.first;

      _quotes = quotes;
      _clients = clients;
      _products = products;
    } catch (_) {
      _quotes = [];
      _clients = [];
      _products = [];
    }
    _loaded = true;
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Text(
            title,
            style: AppTextStyles.labelSmall(context).copyWith(
              fontWeight: FontWeight.w700,
              color: cs.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$count',
              style: AppTextStyles.caption(context).copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteResultTile extends StatelessWidget {
  final Quote quote;

  const _QuoteResultTile({required this.quote});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateFormat = DateFormat('dd MMM yyyy', 'es_CL');
    final currencyFormat = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
      customPattern: '\$#,##0',
    );

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(BootstrapIcons.file_earmark_text, color: cs.primary, size: 18),
      ),
      title: Text(
        '#${quote.folio} · ${quote.clientName}',
        style: AppTextStyles.headline(context),
      ),
      subtitle: Text(
        '${dateFormat.format(quote.date)} · ${currencyFormat.format(quote.total)}',
        style: AppTextStyles.bodySmall(context),
      ),
      onTap: () {
        Navigator.of(context).pop();
        context.push('/quotes/${quote.id}/pdf', extra: quote);
      },
    );
  }
}

class _ClientResultTile extends StatelessWidget {
  final Client client;

  const _ClientResultTile({required this.client});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(BootstrapIcons.person, color: cs.primary, size: 18),
      ),
      title: Text(
        client.name,
        style: AppTextStyles.headline(context),
      ),
      subtitle: client.rut != null
          ? Text('RUT: ${client.rut}', style: AppTextStyles.bodySmall(context))
          : null,
      onTap: () {
        Navigator.of(context).pop();
        context.push('/clients/${client.id}/detail');
      },
    );
  }
}

class _ProductResultTile extends StatelessWidget {
  final Product product;

  const _ProductResultTile({required this.product});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currencyFormat = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
      customPattern: '\$#,##0',
    );

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(BootstrapIcons.box, color: cs.primary, size: 18),
      ),
      title: Text(
        product.description,
        style: AppTextStyles.headline(context),
      ),
      subtitle: Text(
        '${currencyFormat.format(product.priceWithVat)} · ${product.unitOfMeasure}',
        style: AppTextStyles.bodySmall(context),
      ),
      onTap: () {
        Navigator.of(context).pop();
        context.push('/products/${product.id}', extra: product);
      },
    );
  }
}
