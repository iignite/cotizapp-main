import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Formulario para crear o editar un producto.
///
/// Si se recibe un producto existente, lo edita; de lo contrario, crea uno nuevo.
/// El precio ingresado es con IVA y se calcula automáticamente el precio neto.
class ProductFormScreen extends StatefulWidget {
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  bool _isLoading = false;

  late final TextEditingController _codeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _unitOfMeasureController;
  late final TextEditingController _priceWithVatController;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.product?.code);
    _descriptionController = TextEditingController(
      text: widget.product?.description,
    );
    _unitOfMeasureController = TextEditingController(
      text: widget.product?.unitOfMeasure,
    );
    _priceWithVatController = TextEditingController(
      text: widget.product?.priceWithVat.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    _descriptionController.dispose();
    _unitOfMeasureController.dispose();
    _priceWithVatController.dispose();
    super.dispose();
  }

  /// Guarda el producto en Supabase (crear o actualizar).
  ///
  /// Calcula el precio neto dividiendo el precio con IVA entre 1.19.
  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final priceWithVat = double.tryParse(_priceWithVatController.text) ?? 0.0;
    final netPrice = (priceWithVat / 1.19).roundToDouble();

    final product = Product(
      id: widget.product?.id,
      code: _codeController.text,
      description: _descriptionController.text,
      unitOfMeasure: _unitOfMeasureController.text,
      priceWithVat: priceWithVat,
      netPrice: netPrice,
    );

    try {
      if (_isEditing) {
        await _dbService.updateProduct(product);
      } else {
        await _dbService.addProduct(product);
      }

      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text('No se pudo guardar el producto: $e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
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
                          _isEditing ? 'Editar Producto' : 'Nuevo Producto',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                                letterSpacing: -0.5,
                              ),
                        ).animate().fadeIn().slideX(begin: -0.1),
                        const SizedBox(height: 6),
                        Text(
                          'Optimiza tu catálogo con la información clave de cada producto.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                        ).animate().fadeIn(delay: 100.ms),
                        const SizedBox(height: 32),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              children: [
                                _buildTextField(
                                  controller: _codeController,
                                  label: 'Código de Producto (opcional)',
                                  icon: BootstrapIcons.upc_scan,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _descriptionController,
                                  label: 'Descripción o Nombre',
                                  icon: BootstrapIcons.box_seam_fill,
                                  validator: (value) =>
                                      (value == null || value.isEmpty) ? 'Campo requerido' : null,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _unitOfMeasureController,
                                  label: 'Unidad de Medida (ej: UN, Global, etc.)',
                                  icon: BootstrapIcons.rulers,
                                  validator: (value) =>
                                      (value == null || value.isEmpty) ? 'Campo requerido' : null,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _priceWithVatController,
                                  label: 'Precio con IVA',
                                  icon: BootstrapIcons.currency_dollar,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return 'Campo requerido';
                                    if (double.tryParse(value) == null) return 'Ingresa un número válido';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 32),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    icon: Icon(_isEditing
                                        ? BootstrapIcons.check2_all
                                        : BootstrapIcons.plus_circle_fill),
                                    label: Text(
                                      _isEditing ? 'Guardar Cambios' : 'Registrar Producto',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    onPressed: _saveProduct,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }
}
