import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/quote_item.dart';
import 'package:cotizapp/src/models/quote_section.dart';
import 'package:cotizapp/src/models/quote_subsection.dart';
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

/// Formulario de cotización en modo partidas (secciones y subsecciones jerárquicas).
///
/// Permite crear cotizaciones complejas organizadas por partidas y subpartidas,
/// ideales para proyectos con múltiples áreas o categorías.
class ZoneQuoteFormScreen extends StatefulWidget {
  final Quote? quote;
  final bool isDuplicate;

  const ZoneQuoteFormScreen({super.key, this.quote, this.isDuplicate = false});

  @override
  State<ZoneQuoteFormScreen> createState() => _ZoneQuoteFormScreenState();
}

class _ZoneQuoteFormScreenState extends State<ZoneQuoteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dbService = SupabaseDatabaseService();
  final List<QuoteSection> _sections = [];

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
      _sections.addAll(widget.quote!.sections);
      _isLoading = false;
    });
  }

  // --- Hierarchy Management ---

  /// Agrega una nueva sección (partida) a la cotización.
  void _addSection() {
    setState(() {
      _sections.add(QuoteSection(name: 'Nueva Sección'));
    });
  }

  /// Elimina una sección (partida) por su índice.
  void _removeSection(int index) {
    setState(() {
      _sections.removeAt(index);
    });
  }

  /// Muestra un diálogo para editar el nombre de una sección.
  Future<void> _editSectionName(int index) async {
    final section = _sections[index];
    final controller = TextEditingController(text: section.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar nombre de sección'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Nombre'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          FilledButton(
            child: const Text('Guardar'),
            onPressed: () => Navigator.of(context).pop(controller.text),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      setState(() {
        section.name = newName;
      });
    }
  }

  /// Agrega una nueva subsección (subpartida) a una sección existente.
  void _addSubsection(int sectionIndex) {
    setState(() {
      _sections[sectionIndex].subsections.add(
        QuoteSubsection(name: 'Nueva Subsección'),
      );
    });
  }

  /// Elimina una subsección por su índice dentro de la sección padre.
  void _removeSubsection(int sectionIndex, int subsectionIndex) {
    setState(() {
      _sections[sectionIndex].subsections.removeAt(subsectionIndex);
    });
  }

  /// Muestra un diálogo para editar el nombre de una subsección.
  Future<void> _editSubsectionName(
    int sectionIndex,
    int subsectionIndex,
  ) async {
    final subsection = _sections[sectionIndex].subsections[subsectionIndex];
    final controller = TextEditingController(text: subsection.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar nombre de subsección'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Nombre'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          FilledButton(
            child: const Text('Guardar'),
            onPressed: () => Navigator.of(context).pop(controller.text),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      setState(() {
        subsection.name = newName;
      });
    }
  }

  // --- Section Item Management ---

  void _onAddSectionItem(int sectionIndex, QuoteItem item) {
    setState(() {
      _sections[sectionIndex].items.add(item);
    });
  }

  void _onRemoveSectionItem(int sectionIndex, int itemIndex) {
    setState(() {
      _sections[sectionIndex].items.removeAt(itemIndex);
    });
  }

  Future<void> _selectProductForSection(int sectionIndex) async {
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
        _onAddSectionItem(
          sectionIndex,
          QuoteItem.fromProduct(selectedProduct, quantity: quantity),
        );
      }
    }
  }

  Future<void> _addManualItemForSection(int sectionIndex) async {
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController();
    final unitOfMeasureController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final priceController = TextEditingController();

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
              TextFormField(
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
      _onAddSectionItem(sectionIndex, result);
    }
  }

  Future<void> _editSectionItem(int sectionIndex, int itemIndex) async {
    final item = _sections[sectionIndex].items[itemIndex];
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController(text: item.description);
    final unitOfMeasureController =
        TextEditingController(text: item.unitOfMeasure);
    final quantityController =
        TextEditingController(text: item.quantity.toString());
    final priceController = TextEditingController(
      text: (item.unitPrice * 1.19).round().toString(),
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
              TextFormField(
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
        _sections[sectionIndex].items[itemIndex] = result;
      });
    }
  }

  // --- Item Management ---

  void _onAddItem(int sectionIndex, int subsectionIndex, QuoteItem item) {
    setState(
      () =>
          _sections[sectionIndex].subsections[subsectionIndex].items.add(item),
    );
  }

  void _onRemoveItem(int sectionIndex, int subsectionIndex, int itemIndex) {
    setState(
      () => _sections[sectionIndex].subsections[subsectionIndex].items.removeAt(
        itemIndex,
      ),
    );
  }

  Future<void> _selectProduct(int sectionIndex, int subsectionIndex) async {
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
        _onAddItem(
          sectionIndex,
          subsectionIndex,
          QuoteItem.fromProduct(selectedProduct, quantity: quantity),
        );
      }
    }
  }

  Future<void> _addManualItem(int sectionIndex, int subsectionIndex) async {
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController();
    final unitOfMeasureController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final priceController = TextEditingController();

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
              TextFormField(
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
      _onAddItem(sectionIndex, subsectionIndex, result);
    }
  }

  Future<void> _editItem(
    int sectionIndex,
    int subsectionIndex,
    int itemIndex,
  ) async {
    final item =
        _sections[sectionIndex].subsections[subsectionIndex].items[itemIndex];
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController(text: item.description);
    final unitOfMeasureController =
        TextEditingController(text: item.unitOfMeasure);
    final quantityController =
        TextEditingController(text: item.quantity.toString());
    final priceController = TextEditingController(
      text: (item.unitPrice * 1.19).round().toString(),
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
              TextFormField(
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
        _sections[sectionIndex].subsections[subsectionIndex].items[itemIndex] =
            result;
      });
    }
  }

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

  /// Convierte la cotización por partidas a modo simple (lista plana).
  ///
  /// Agrupa todos los ítems en una sección "General" y redirige al editor simple.
  void _convertToSimpleQuote() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cambiar a modo simple'),
        content: const Text(
          'Se perderá la estructura de partidas y todas las subsecciones. Todos los ítems se agruparán en una sola lista plana. ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    if (!mounted) return;

    final discountPercent = double.tryParse(_discountController.text) ?? 0.0;
    final quote = Quote(
      id: widget.quote?.id,
      folio: widget.quote?.folio ?? 0,
      workId: _selectedWork?.id,
      clientId: _selectedClient?.id ?? '',
      clientName: _selectedClient?.name ?? '',
      date: widget.quote?.date ?? DateTime.now(),
      sections: [
        QuoteSection(
          name: 'General',
          items: Quote(
            folio: 0,
            clientId: '',
            clientName: '',
            date: DateTime.now(),
            sections: _sections,
          ).items,
        )
      ],
      paymentConditions: _paymentConditionsController.text,
      notes: _notesController.text,
      globalDiscountPercent: discountPercent,
    );

    context.pushReplacement('/quotes/new', extra: {
      'quote': quote,
      'isDuplicate': widget.isDuplicate,
    });
  }

  /// Guarda la cotización por partidas en Supabase y redirige al PDF.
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
    // Validar que exista al menos un ítem en alguna subsección
    bool hasItems = false;
    for (final section in _sections) {
      if (section.items.isNotEmpty) {
        hasItems = true;
        break;
      }
      for (final subsection in section.subsections) {
        if (subsection.items.isNotEmpty) {
          hasItems = true;
          break;
        }
      }
      if (hasItems) break;
    }

    if (!hasItems) {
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
        sections: _sections,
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
      debugPrint('Error al guardar cotización por partidas: $e');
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
      sections: _sections,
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
          if (_sections.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                onPressed: _convertToSimpleQuote,
                icon: const Icon(BootstrapIcons.file_earmark_text_fill),
                tooltip: 'Cambiar a modo simple',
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
                          _isEditing ? 'Editar por Partidas' : 'Nueva Cotización por Partidas',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                                letterSpacing: -0.5,
                              ),
                        ).animate().fadeIn().slideX(begin: -0.1),
                        const SizedBox(height: 6),
                        Text(
                          'Estructura tu presupuesto de forma profesional.',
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
                        
                        // Lista de Partidas
                        if (_sections.isEmpty)
                          _EmptyState(onAddSection: _addSection)
                        else ...[
                          ..._sections.asMap().entries.map((entry) {
                            final index = entry.key;
                            final section = entry.value;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: _SectionCard(
                                section: section,
                                sectionIndex: index,
                                currencyFormatter: currencyFormatter,
                                onAddSubsection: () => _addSubsection(index),
                                onEditSectionName: () => _editSectionName(index),
                                onRemoveSection: () => _removeSection(index),
                                onAddProduct: (subIndex) => _selectProduct(index, subIndex),
                                onAddManual: (subIndex) => _addManualItem(index, subIndex),
                                onEditSubsectionName: (subIndex) => _editSubsectionName(index, subIndex),
                                onRemoveSubsection: (subIndex) => _removeSubsection(index, subIndex),
                                onRemoveItem: (subIndex, itemIndex) => _onRemoveItem(index, subIndex, itemIndex),
                                onEditItem: (subIndex, itemIndex) => _editItem(index, subIndex, itemIndex),
                                onAddProductToSection: () => _selectProductForSection(index),
                                onAddManualToSection: () => _addManualItemForSection(index),
                                onRemoveSectionItem: (itemIndex) => _onRemoveSectionItem(index, itemIndex),
                                onEditSectionItem: (itemIndex) => _editSectionItem(index, itemIndex),
                              ).animate().fadeIn(duration: 400.ms, delay: (100 * index).ms).slideY(begin: 0.05),
                            );
                          }),
                          Center(
                            child: OutlinedButton.icon(
                              onPressed: _addSection,
                              icon: const Icon(BootstrapIcons.plus_lg),
                              label: const Text('Añadir Nueva Partida', style: TextStyle(fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(minimumSize: const Size(200, 56)),
                            ),
                          ).animate().fadeIn(delay: 300.ms),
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

/// Widget que representa una partida (sección) dentro del formulario por partidas.
///
/// Muestra el nombre de la sección, sus ítems directos, subsecciones y
/// botones para agregar ítems, subsecciones o renombrar/eliminar la partida.
class _SectionCard extends StatelessWidget {
  final QuoteSection section;
  final int sectionIndex;
  final NumberFormat currencyFormatter;
  final VoidCallback onAddSubsection;
  final VoidCallback onEditSectionName;
  final VoidCallback onRemoveSection;
  final Function(int) onAddProduct;
  final Function(int) onAddManual;
  final Function(int) onEditSubsectionName;
  final Function(int) onRemoveSubsection;
  final Function(int, int) onRemoveItem;
  final Function(int, int) onEditItem;

  // Nuevos callbacks para ítems de sección
  final VoidCallback onAddProductToSection;
  final VoidCallback onAddManualToSection;
  final Function(int) onRemoveSectionItem;
  final Function(int) onEditSectionItem;

  const _SectionCard({
    required this.section,
    required this.sectionIndex,
    required this.currencyFormatter,
    required this.onAddSubsection,
    required this.onEditSectionName,
    required this.onRemoveSection,
    required this.onAddProduct,
    required this.onAddManual,
    required this.onEditSubsectionName,
    required this.onRemoveSubsection,
    required this.onRemoveItem,
    required this.onEditItem,
    required this.onAddProductToSection,
    required this.onAddManualToSection,
    required this.onRemoveSectionItem,
    required this.onEditSectionItem,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${sectionIndex + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onEditSectionName,
                  icon: const Icon(BootstrapIcons.pencil),
                  color: Theme.of(context).colorScheme.primary,
                  tooltip: 'Renombrar partida',
                ),
                IconButton(
                  onPressed: onRemoveSection,
                  icon: const Icon(BootstrapIcons.trash),
                  color: Theme.of(context).colorScheme.error,
                  tooltip: 'Eliminar partida',
                ),
              ],
            ),
          ),
          // Lista de ítems de la sección
          if (section.items.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: section.items.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = section.items[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    item.description,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    '${item.quantity} ${item.unitOfMeasure} x ${currencyFormatter.format(item.unitPrice)}',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currencyFormatter.format(item.total),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      PopupMenuButton(
                        icon: Icon(
                          BootstrapIcons.three_dots_vertical,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 18,
                        ),
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(BootstrapIcons.pencil, size: 16),
                                SizedBox(width: 8),
                                Text('Editar'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  BootstrapIcons.trash,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Eliminar',
                                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                                ),
                              ],
                            ),
                          ),
                        ],
                        onSelected: (value) {
                          if (value == 'edit') {
                            onEditSectionItem(index);
                          } else if (value == 'delete') {
                            onRemoveSectionItem(index);
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),

          // Botones para agregar ítems a la sección
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onAddProductToSection,
                  icon: const Icon(BootstrapIcons.plus, size: 18),
                  label: const Text('Añadir producto'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onAddManualToSection,
                  icon: const Icon(BootstrapIcons.pencil, size: 18),
                  label: const Text('Ítem manual'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),

          if (section.subsections.isEmpty && section.items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Text(
                      'Esta partida está vacía',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: onAddSubsection,
                      child: const Text('Añadir subsección'),
                    ),
                  ],
                ),
              ),
            )
          else if (section.subsections.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: section.subsections.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, subIndex) {
                final subsection = section.subsections[subIndex];
                return _SubsectionCard(
                  subsection: subsection,
                  sectionIndex: sectionIndex,
                  subsectionIndex: subIndex,
                  currencyFormatter: currencyFormatter,
                  onAddProduct: () => onAddProduct(subIndex),
                  onAddManual: () => onAddManual(subIndex),
                  onEditName: () => onEditSubsectionName(subIndex),
                  onRemove: () => onRemoveSubsection(subIndex),
                  onRemoveItem: (itemIndex) => onRemoveItem(subIndex, itemIndex),
                  onEditItem: (itemIndex) => onEditItem(subIndex, itemIndex),
                );
              },
            ),
          if (section.subsections.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: OutlinedButton.icon(
                onPressed: onAddSubsection,
                icon: const Icon(BootstrapIcons.plus),
                label: const Text('Añadir subsección'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Widget que representa una subpartida (subsección) dentro de una partida.
///
/// Muestra los ítems agrupados con numeración jerárquica y botones
/// para agregar productos, editar nombres o eliminar la subsección.
class _SubsectionCard extends StatelessWidget {
  final QuoteSubsection subsection;
  final int sectionIndex;
  final int subsectionIndex;
  final NumberFormat currencyFormatter;
  final VoidCallback onAddProduct;
  final VoidCallback onAddManual;
  final VoidCallback onEditName;
  final VoidCallback onRemove;
  final Function(int) onRemoveItem;
  final Function(int) onEditItem;

  const _SubsectionCard({
    required this.subsection,
    required this.sectionIndex,
    required this.subsectionIndex,
    required this.currencyFormatter,
    required this.onAddProduct,
    required this.onAddManual,
    required this.onEditName,
    required this.onRemove,
    required this.onRemoveItem,
    required this.onEditItem,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: cs.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(11),
              ),
            ),
            child: Row(
              children: [
                Text(
                  '${sectionIndex + 1}.${subsectionIndex + 1}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    subsection.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onEditName,
                  icon: const Icon(BootstrapIcons.pencil, size: 16),
                  color: cs.onSurfaceVariant,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(BootstrapIcons.x_lg, size: 16),
                  color: Colors.red.shade300,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          if (subsection.items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: onAddProduct,
                    icon: const Icon(BootstrapIcons.cart_plus, size: 16),
                    label: const Text('Producto'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: onAddManual,
                    icon: const Icon(BootstrapIcons.pencil, size: 16),
                    label: const Text('Manual'),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: subsection.items.length,
              separatorBuilder: (context, index) => const Divider(height: 16),
              itemBuilder: (context, itemIndex) {
                final item = subsection.items[itemIndex];
                return Row(
                  children: [
                    Text(
                      '${sectionIndex + 1}.${subsectionIndex + 1}.${itemIndex + 1}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.description,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '${item.quantity} ${item.unitOfMeasure} x ${currencyFormatter.format(item.unitPrice)}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      currencyFormatter.format(item.total),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton(
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Editar'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Eliminar', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                      onSelected: (value) {
                        if (value == 'edit') {
                          onEditItem(itemIndex);
                        } else if (value == 'delete') {
                          onRemoveItem(itemIndex);
                        }
                      },
                      child: Icon(
                        BootstrapIcons.three_dots_vertical,
                        size: 16,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
              },
            ),
          if (subsection.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onAddProduct,
                    icon: const Icon(BootstrapIcons.plus, size: 16),
                    label: const Text('Añadir ítem'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Widget de estado vacío que se muestra cuando no hay partidas creadas.
class _EmptyState extends StatelessWidget {
  final VoidCallback onAddSection;

  const _EmptyState({required this.onAddSection});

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
              BootstrapIcons.layers,
              color: cs.primary,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Comienza tu presupuesto',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Añade tu primera partida (ej: Instalación Eléctrica) para organizar los ítems.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAddSection,
            icon: const Icon(BootstrapIcons.plus_lg),
            label: const Text('Añadir partida'),
          ),
        ],
      ),
    );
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
