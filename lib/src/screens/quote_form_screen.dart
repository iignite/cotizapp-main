import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/quote_item.dart';
import 'package:cotizapp/src/models/quote_section.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:cotizapp/src/screens/selection/client_selection_screen.dart';
import 'package:cotizapp/src/screens/selection/product_selection_screen.dart';
import 'package:cotizapp/src/services/connectivity_service.dart';
import 'package:cotizapp/src/services/offline_cache_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/theme/app_theme.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Formulario de cotización en modo simple (lista plana de ítems).
///
/// Permite crear, editar o duplicar cotizaciones con un solo bloque de ítems.
/// Los ítems se envuelven en una sección "General" para compatibilidad con el modelo.
class QuoteFormScreen extends StatefulWidget {
  final Quote? quote;
  final bool isDuplicate;

  const QuoteFormScreen({super.key, this.quote, this.isDuplicate = false});

  @override
  State<QuoteFormScreen> createState() => _QuoteFormScreenState();
}

class _QuoteFormScreenState extends State<QuoteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dbService = SupabaseDatabaseService();
  final List<QuoteItem> _items = [];

  late final TextEditingController _paymentConditionsController;
  late final TextEditingController _notesController;
  late final TextEditingController _discountController;

  Client? _selectedClient;
  Work? _selectedWork;
  CompanyProfile? _profile;
  bool _isLoading = false;

  bool get _isEditing => widget.quote != null && !widget.isDuplicate;

  /// Indica si el plan activo es gratuito.
  bool get _isFree => _profile?.isFree ?? true;

  final NumberFormat currencyFormatter = NumberFormat.currency(
    locale: 'es_CL',
    symbol: '\$',
    decimalDigits: 0,
    customPattern: '\$ #,##0',
  );

  @override
  void initState() {
    super.initState();
    _paymentConditionsController = TextEditingController(
      text: widget.quote?.paymentConditions,
    );
    _notesController = TextEditingController(text: widget.quote?.notes);
    _discountController = TextEditingController(
      text: widget.quote != null && widget.quote!.globalDiscountPercent > 0
          ? widget.quote!.globalDiscountPercent.toStringAsFixed(0)
          : '0',
    );

    _loadProfile();

    if (widget.quote != null) {
      _loadQuoteData();
    }
  }

  /// Carga el perfil de la empresa para determinar el plan activo.
  Future<void> _loadProfile() async {
    final profile = await _dbService.getProfile();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      // En plan Free los descuentos no estan disponibles.
      if (_isFree) {
        _discountController.text = '0';
      }
    });
  }

  /// Carga los datos de una cotización existente para edición.
  Future<void> _loadQuoteData() async {
    setState(() => _isLoading = true);
    final client = await _dbService.getClientById(
      widget.quote!.clientId,
    );
    Work? work;
    if (widget.quote!.workId != null) {
      work = await _dbService.getWorkById(widget.quote!.workId!);
    }
    if (!mounted) return;
    setState(() {
      _selectedClient = client;
      _selectedWork = work;
      _items.addAll(widget.quote!.items);
      _isLoading = false;
    });
  }

  void _onAddItem(QuoteItem item) {
    setState(() => _items.add(item));
  }

  void _onRemoveItem(int index) {
    setState(() => _items.removeAt(index));
  }

  /// Abre la pantalla de selección de cliente y actualiza el cliente seleccionado.
  Future<void> _selectClient() async {
    final selected = await Navigator.of(context).push<Client>(
      MaterialPageRoute(builder: (context) => const ClientSelectionScreen()),
    );
    if (!mounted) return;
    if (selected != null) {
      setState(() => _selectedClient = selected);
    }
  }

  /// Abre un diálogo para seleccionar una obra existente.
  Future<void> _selectWork() async {
    final isOffline = !ConnectivityService().isOnline;
    final selected = await showDialog<Work>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seleccionar Obra'),
        content: SizedBox(
          width: double.maxFinite,
          child: isOffline
              ? _buildOfflineWorksList()
              : _buildOnlineWorksList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (selected != null) {
      setState(() => _selectedWork = selected);
    }
  }

  Widget _buildOnlineWorksList() {
    final worksStream = _dbService.getWorks();
    return StreamBuilder<List<Work>>(
      stream: worksStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final works = snapshot.data ?? [];
        if (works.isEmpty) {
          return const Text('No hay obras registradas.');
        }
        OfflineCacheService().saveWorks(works);
        return _buildWorksListView(works);
      },
    );
  }

  Widget _buildOfflineWorksList() {
    final works = OfflineCacheService().getWorks();
    if (works.isEmpty) {
      return const Text('No hay obras en cache. Conectate a internet para cargarlas.');
    }
    return _buildWorksListView(works);
  }

  Widget _buildWorksListView(List<Work> works) {
    return ListView.builder(
      shrinkWrap: true,
      itemCount: works.length,
      itemBuilder: (context, index) {
        final work = works[index];
        return ListTile(
          title: Text(work.name),
          subtitle: work.address != null ? Text(work.address!) : null,
          onTap: () => Navigator.pop(context, work),
        );
      },
    );
  }

  /// Abre la pantalla de selección de producto y agrega el ítem seleccionado.
  Future<void> _selectProduct() async {
    final selectedProduct = await Navigator.of(context).push<Product>(
      MaterialPageRoute(builder: (context) => const ProductSelectionScreen()),
    );
    if (!mounted) return;
    if (selectedProduct != null) {
      final quantityController = TextEditingController(text: '1');
      final quantity = await showDialog<int>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(selectedProduct.description),
          content: TextField(
            controller: quantityController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Cantidad'),
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            FilledButton(
              child: const Text('Añadir'),
              onPressed: () {
                final parsed = int.tryParse(quantityController.text) ?? 1;
                Navigator.of(dialogContext).pop(parsed);
              },
            ),
          ],
        ),
      );

      if (!mounted) return;
      if (quantity != null && quantity > 0) {
        _onAddItem(QuoteItem.fromProduct(selectedProduct, quantity: quantity));
      }
    }
  }

  /// Muestra un diálogo para agregar un ítem manual (sin seleccionar del catálogo).
  Future<void> _addManualItem() async {
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController();
    final unitOfMeasureController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final priceController = TextEditingController();
    final discountController = TextEditingController(text: '0');

    final result = await showDialog<QuoteItem>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Añadir ítem manual'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Campo requerido' : null,
              ),
              TextFormField(
                controller: unitOfMeasureController,
                decoration: const InputDecoration(
                  labelText: 'Unidad de medida',
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Campo requerido' : null,
              ),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: quantityController,
                      decoration: const InputDecoration(labelText: 'Cantidad'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        return (parsed == null || parsed <= 0)
                            ? 'Debe ser mayor a 0'
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Tooltip(
                      message: _isFree ? 'Descuentos disponibles en Plan Pro o Enterprise' : '',
                      child: TextFormField(
                        controller: discountController,
                        readOnly: _isFree,
                        decoration: InputDecoration(
                          labelText: 'Dto %',
                          suffixIcon: _isFree
                              ? const Icon(BootstrapIcons.lock_fill, size: 16)
                              : null,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (value) {
                          if (_isFree) return null;
                          if (value == null || value.isEmpty) return null;
                          final parsed = double.tryParse(value);
                          if (parsed == null) return 'Inválido';
                          if (parsed < 0 || parsed > 100) return '0-100';
                          return null;
                        },
                      ),
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: priceController,
                decoration: const InputDecoration(labelText: 'Precio con IVA'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final parsed = double.tryParse(value ?? '');
                  return (parsed == null || parsed <= 0)
                      ? 'Debe ser mayor a 0'
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          FilledButton(
            child: const Text('Añadir'),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final priceWithVat =
                    double.tryParse(priceController.text) ?? 0.0;
                final netPrice = (priceWithVat / 1.19).round().toDouble();

                final item = QuoteItem(
                  description: descriptionController.text,
                  unitOfMeasure: unitOfMeasureController.text,
                  quantity: int.parse(quantityController.text),
                  unitPrice: netPrice,
                  discountPercent: _isFree ? 0.0 : (double.tryParse(discountController.text) ?? 0.0),
                );
                Navigator.of(context).pop(item);
              }
            },
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (result != null) {
      _onAddItem(result);
    }
  }

  /// Muestra un diálogo para editar un ítem existente en la lista.
  Future<void> _editItem(int index) async {
    final item = _items[index];
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController(text: item.description);
    final unitOfMeasureController =
        TextEditingController(text: item.unitOfMeasure);
    final quantityController =
        TextEditingController(text: item.quantity.toString());
    final priceController = TextEditingController(
      text: (item.unitPrice * 1.19).round().toString(),
    );
    final discountController = TextEditingController(
      text: item.discountPercent > 0 ? item.discountPercent.toStringAsFixed(0) : '0',
    );

    final result = await showDialog<QuoteItem>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar ítem'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Campo requerido' : null,
              ),
              TextFormField(
                controller: unitOfMeasureController,
                decoration: const InputDecoration(
                  labelText: 'Unidad de medida',
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Campo requerido' : null,
              ),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: quantityController,
                      decoration: const InputDecoration(labelText: 'Cantidad'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        return (parsed == null || parsed <= 0)
                            ? 'Debe ser mayor a 0'
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Tooltip(
                      message: _isFree ? 'Descuentos disponibles en Plan Pro o Enterprise' : '',
                      child: TextFormField(
                        controller: discountController,
                        readOnly: _isFree,
                        decoration: InputDecoration(
                          labelText: 'Dto %',
                          suffixIcon: _isFree
                              ? const Icon(BootstrapIcons.lock_fill, size: 16)
                              : null,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (value) {
                          if (_isFree) return null;
                          if (value == null || value.isEmpty) return null;
                          final parsed = double.tryParse(value);
                          if (parsed == null) return 'Inválido';
                          if (parsed < 0 || parsed > 100) return '0-100';
                          return null;
                        },
                      ),
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: priceController,
                decoration: const InputDecoration(labelText: 'Precio con IVA'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final parsed = double.tryParse(value ?? '');
                  return (parsed == null || parsed <= 0)
                      ? 'Debe ser mayor a 0'
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          FilledButton(
            child: const Text('Guardar'),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final priceWithVat =
                    double.tryParse(priceController.text) ?? 0.0;
                final netPrice = (priceWithVat / 1.19).round().toDouble();

                final newItem = QuoteItem(
                  description: descriptionController.text,
                  unitOfMeasure: unitOfMeasureController.text,
                  quantity: int.parse(quantityController.text),
                  unitPrice: netPrice,
                  discountPercent: _isFree ? 0.0 : (double.tryParse(discountController.text) ?? 0.0),
                );
                Navigator.of(context).pop(newItem);
              }
            },
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (result != null) {
      setState(() {
        _items[index] = result;
      });
    }
  }

  /// Convierte la cotización simple a modo partidas y redirige al editor complejo.
  void _convertToProjectQuote() {
    final discountPercent = double.tryParse(_discountController.text) ?? 0.0;
    final quote = Quote(
      id: widget.quote?.id,
      folio: widget.quote?.folio ?? 0,
      clientId: _selectedClient?.id ?? '',
      clientName: _selectedClient?.name ?? '',
      date: widget.quote?.date ?? DateTime.now(),
      sections: [QuoteSection(name: 'General', items: List.from(_items))],
      paymentConditions: _paymentConditionsController.text,
      notes: _notesController.text,
      globalDiscountPercent: discountPercent,
    );

    // Navegar al editor por zonas reemplazando la ruta actual
    context.pushReplacement('/new-project-quote', extra: {
      'quote': quote,
      'isDuplicate': widget.isDuplicate,
    });
  }

  /// Guarda la cotización en Supabase (crear o actualizar) y redirige al PDF.
  Future<void> _saveQuote() async {
    if (!ConnectivityService().isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay conexion a internet. Conectate para guardar la cotizacion.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona un cliente antes de guardar.'),
        ),
      );
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Añade al menos un ítem a la cotización.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final folio = _isEditing
          ? widget.quote!.folio
          : await _dbService.getNextFolio();

      final discountPercent = double.tryParse(_discountController.text) ?? 0.0;

      final quote = Quote(
        id: widget.quote?.id,
        folio: folio,
        workId: _selectedWork?.id,
        clientId: _selectedClient!.id!,
        clientName: _selectedClient!.name,
        date: _isEditing ? widget.quote!.date : DateTime.now(),
        sections: [QuoteSection(name: 'General', items: _items)],
        paymentConditions: _paymentConditionsController.text,
        notes: _notesController.text,
        globalDiscountPercent: discountPercent,
      );

      late final Quote savedQuote;
      if (_isEditing) {
        savedQuote = await _dbService.updateQuote(quote);
      } else {
        savedQuote = await _dbService.addQuote(quote);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cotización guardada con éxito'),
            backgroundColor: Colors.green,
          ),
        );
        // Usamos context.push para ir al PDF y mantener el stack de navegación
        context.push('/quotes/${savedQuote.id}/pdf', extra: savedQuote);
      }
    } catch (e) {
      debugPrint('Error al guardar cotización: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Muestra un diálogo de confirmación antes de descartar los cambios.
  Future<void> _confirmDiscard() async {
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Descartar cambios?'),
        content: const Text('Tienes cambios sin guardar. ¿Seguro que quieres salir?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (shouldDiscard == true && mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final discountPercent = double.tryParse(_discountController.text) ?? 0.0;
    final tempQuote = Quote(
      folio: 0,
      clientId: _selectedClient?.id ?? '',
      clientName: _selectedClient?.name ?? '',
      date: DateTime.now(),
      sections: [QuoteSection(name: 'General', items: _items)],
      globalDiscountPercent: discountPercent,
    );

    final isOffline = !ConnectivityService().isOnline;

    return PopScope(
      canPop: false,
      // ignore: deprecated_member_use
      onPopInvoked: (didPop) {
        if (didPop) return;
        _confirmDiscard();
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => _confirmDiscard(),
            icon: const Icon(BootstrapIcons.arrow_left),
          ),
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
                          'Modo offline — no se puede guardar',
                          style: TextStyle(fontSize: 12, color: Colors.orange),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        actions: [
          if (_items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                onPressed: _convertToProjectQuote,
                icon: const Icon(BootstrapIcons.layers_fill),
                tooltip: 'Cambiar a modo partidas',
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: _isLoading || isOffline ? null : _saveQuote,
              icon: const Icon(BootstrapIcons.cloud_upload_fill),
              label: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(minimumSize: const Size(120, 45)),
            ),
          ),
        ],
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? 'Editar Cotización' : 'Nueva Cotización',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                                letterSpacing: -0.5,
                              ),
                        ).animate().fadeIn().slideX(begin: -0.1),
                        const SizedBox(height: 6),
                        Text(
                          'Genera una propuesta profesional en minutos.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                        ).animate().fadeIn(delay: 100.ms),
                        const SizedBox(height: 32),
                        
                        // Selección de Cliente
                        Card(
                          child: ListTile(
                            onTap: _selectClient,
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                              foregroundColor: Theme.of(context).colorScheme.tertiary,
                              child: const Icon(BootstrapIcons.person_check_fill),
                            ),
                            title: Text(
                              _selectedClient?.name ?? 'Selecciona un cliente',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: _selectedClient == null
                                        ? Theme.of(context).colorScheme.onSurfaceVariant
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                            ),
                            subtitle: Text(
                              _selectedClient?.rut ?? 'Toca para buscar en tu base de datos',
                            ),
                            trailing: const Icon(BootstrapIcons.chevron_right),
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

                        const SizedBox(height: 12),

                        // Selección de Obra (opcional)
                        Card(
                          child: ListTile(
                            onTap: _selectWork,
                            leading: CircleAvatar(
                              backgroundColor: AppColors.warning.withValues(alpha: 0.1),
                              foregroundColor: AppColors.warning,
                              child: const Icon(BootstrapIcons.building),
                            ),
                            title: Text(
                              _selectedWork?.name ?? 'Asociar a una obra (opcional)',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: _selectedWork == null
                                        ? Theme.of(context).colorScheme.onSurfaceVariant
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                            ),
                            subtitle: Text(
                              _selectedWork?.address ?? 'Toca para buscar obras',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_selectedWork != null)
                                  IconButton(
                                    icon: const Icon(BootstrapIcons.x_lg, size: 18),
                                    onPressed: () => setState(() => _selectedWork = null),
                                    tooltip: 'Quitar obra',
                                  ),
                                const Icon(BootstrapIcons.chevron_right),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.1),

                        const SizedBox(height: 24),
                        
                        // Lista de ítems
                        if (_items.isEmpty)
                          _EmptyItemsState(
                            onAddProduct: _selectProduct,
                            onAddManual: _addManualItem,
                          )
                        else ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Detalle de Productos',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                              ),
                              Text(
                                '${_items.length} ítems',
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ).animate().fadeIn(delay: 300.ms),
                          const SizedBox(height: 12),
                          Card(
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(12),
                              itemCount: _items.length,
                              separatorBuilder: (context, index) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                return _QuoteItemTile(
                                  item: item,
                                  currencyFormatter: currencyFormatter,
                                  onDelete: () => _onRemoveItem(index),
                                  onEdit: () => _editItem(index),
                                );
                              },
                            ),
                          ).animate().fadeIn(delay: 350.ms),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _selectProduct,
                                  icon: const Icon(BootstrapIcons.cart_plus_fill, size: 18),
                                  label: const Text('Catálogo', style: TextStyle(fontSize: 13)),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _addManualItem,
                                  icon: const Icon(BootstrapIcons.pencil_square, size: 18),
                                  label: const Text('Manual', style: TextStyle(fontSize: 13)),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                                ),
                              ),
                            ],
                          ).animate().fadeIn(delay: 400.ms),
                        ],
                        
                        const SizedBox(height: 32),
                        
                        // Condiciones y Notas
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Condiciones y Notas',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: Tooltip(
                                        message: _isFree
                                            ? 'Descuentos disponibles en Plan Pro o Enterprise'
                                            : '',
                                        child: TextFormField(
                                          controller: _discountController,
                                          readOnly: _isFree,
                                          decoration: InputDecoration(
                                            labelText: 'Descuento Global (%)',
                                            prefixIcon: const Icon(BootstrapIcons.percent),
                                            suffixIcon: _isFree
                                                ? const Icon(BootstrapIcons.lock_fill, size: 16)
                                                : null,
                                          ),
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          validator: (value) {
                                            if (_isFree) return null;
                                            if (value == null || value.isEmpty) return null;
                                            final parsed = double.tryParse(value);
                                            if (parsed == null) return 'Valor inválido';
                                            if (parsed < 0 || parsed > 100) return 'Debe ser entre 0 y 100';
                                            return null;
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 3,
                                      child: TextFormField(
                                        controller: _paymentConditionsController,
                                        decoration: const InputDecoration(
                                          labelText: 'Condiciones de Pago',
                                          prefixIcon: Icon(BootstrapIcons.credit_card_fill),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _notesController,
                                  decoration: const InputDecoration(
                                    labelText: 'Observaciones Adicionales',
                                    prefixIcon: Icon(BootstrapIcons.journal_text),
                                  ),
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(delay: 450.ms),
                        
                        const SizedBox(height: 32),
                        
                        // Totales
                        _TotalsCard(
                          quote: tempQuote,
                          currencyFormatter: currencyFormatter,
                        ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
                      ],
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

/// Widget que representa un ítem individual en la lista de la cotización.
///
/// Muestra descripción, cantidad, unidad de medida, precio unitario, total,
/// y botones de editar y eliminar.
class _QuoteItemTile extends StatelessWidget {
  final QuoteItem item;
  final NumberFormat currencyFormatter;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _QuoteItemTile({
    required this.item,
    required this.currencyFormatter,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(BootstrapIcons.box, color: cs.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.quantity} ${item.unitOfMeasure} · ${currencyFormatter.format(item.unitPrice)} c/u',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                if (item.discountPercent > 0)
                  Text(
                    'Descuento: ${item.discountPercent.toStringAsFixed(0)}%',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.green.shade600, fontWeight: FontWeight.w500),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                currencyFormatter.format(item.total),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(BootstrapIcons.pencil),
                    color: Theme.of(context).colorScheme.primary,
                    iconSize: 20,
                    tooltip: 'Editar',
                  ),
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(BootstrapIcons.trash),
                    color: Theme.of(context).colorScheme.error,
                    iconSize: 20,
                    tooltip: 'Eliminar',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Widget de estado vacío que se muestra cuando la cotización no tiene ítems.
///
/// Ofrece botones para agregar productos desde el catálogo o crear ítems manuales.
class _EmptyItemsState extends StatelessWidget {
  final VoidCallback onAddProduct;
  final VoidCallback onAddManual;

  const _EmptyItemsState({
    required this.onAddProduct,
    required this.onAddManual,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 64,
                width: 64,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  BootstrapIcons.stars,
                  color: cs.primary,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sin ítems aún',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Agrega productos existentes o crea ítems manuales para armar tu propuesta.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onAddProduct,
                    icon: const Icon(BootstrapIcons.cart_plus),
                    label: const Text('Añadir producto'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onAddManual,
                    icon: const Icon(BootstrapIcons.pencil_square),
                    label: const Text('Ítem manual'),
                  ),
                ],
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms, curve: Curves.easeOut)
        .scale(begin: const Offset(0.96, 0.96));
  }
}

/// Tarjeta que muestra el resumen de totales (Subtotal, IVA, Total).
class _TotalsCard extends StatelessWidget {
  final Quote quote;
  final NumberFormat currencyFormatter;

  const _TotalsCard({required this.quote, required this.currencyFormatter});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Resumen',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            if (quote.globalDiscountPercent > 0) ...[
              _TotalRow(
                label: 'Subtotal sin descuento',
                value: currencyFormatter.format(quote.subtotal / (1 - quote.globalDiscountPercent / 100)),
              ),
              const SizedBox(height: 8),
              _TotalRow(
                label: 'Descuento (${quote.globalDiscountPercent.toStringAsFixed(0)}%)',
                value: '-${currencyFormatter.format(quote.subtotal / (1 - quote.globalDiscountPercent / 100) - quote.subtotal)}',
                valueColor: Colors.green.shade600,
              ),
              const SizedBox(height: 8),
            ],
            _TotalRow(
              label: 'Subtotal',
              value: currencyFormatter.format(quote.subtotal),
            ),
            const SizedBox(height: 8),
            _TotalRow(
              label: 'IVA (19%)',
              value: currencyFormatter.format(quote.tax),
            ),
            const SizedBox(height: 16),
            _TotalRow(
              label: 'Total',
              value: currencyFormatter.format(quote.total),
              isTotal: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila individual dentro de la tarjeta de totales.
///
/// Soporta un modo destacado ([isTotal]) para la línea del monto final.
class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isTotal;
  final Color? valueColor;

  const _TotalRow({
    required this.label,
    required this.value,
    this.isTotal = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: isTotal
              ? Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  )
              : Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
        ),
        Text(
          value,
          style: isTotal
              ? Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  )
              : Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: valueColor,
                  ),
        ),
      ],
    );
  }
}
