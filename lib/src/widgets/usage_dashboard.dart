import 'dart:async';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:flutter/material.dart';

/// Panel de consumo de recursos del usuario.
///
/// Muestra barras de progreso para cada recurso limitado del plan Free:
/// cotizaciones, clientes, productos, obras y bitácoras.
/// Se actualiza automáticamente al volver a la pantalla y al pulsar el botón de refrescar.
class UsageDashboard extends StatefulWidget {
  const UsageDashboard({super.key});

  @override
  State<UsageDashboard> createState() => _UsageDashboardState();
}

class _UsageDashboardState extends State<UsageDashboard> {
  final _dbService = SupabaseDatabaseService();
  Map<String, int> _counts = {};
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshCounts();
    // Refresca cada 30 segundos para mantener datos actualizados
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refreshCounts());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshCounts() async {
    final counts = await _dbService.getResourceCounts();
    if (mounted) {
      setState(() => _counts = counts);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ValueListenableBuilder<CompanyProfile?>(
      valueListenable: _dbService.profileNotifier,
      builder: (context, profile, _) {
        if (profile == null) return const SizedBox.shrink();
        final isPaid = profile.isPaid;
        final planLabel = profile.isEnterprise
            ? 'Plan Enterprise · Acceso ilimitado'
            : isPaid
                ? 'Plan Profesional · Acceso ilimitado'
                : 'Plan Gratis · Limites mensuales';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Consumo del mes',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                ),
                IconButton(
                  onPressed: _refreshCounts,
                  icon: Icon(BootstrapIcons.arrow_clockwise, size: 18, color: cs.primary),
                  tooltip: 'Actualizar',
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              planLabel,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            _UsageBar(
              label: 'Cotizaciones',
              icon: BootstrapIcons.file_earmark_text,
              used: _counts['quotes'] ?? profile.quotesUsedThisMonth,
              limit: isPaid ? null : profile.quotesLimit,
              color: cs.primary,
            ),
            const SizedBox(height: 12),
            _UsageBar(
              label: 'Clientes',
              icon: BootstrapIcons.people,
              used: _counts['clients'] ?? 0,
              limit: isPaid ? null : profile.clientsLimit,
              color: _deriveColor(cs.primary, 0.5),
            ),
            const SizedBox(height: 12),
            _UsageBar(
              label: 'Productes',
              icon: BootstrapIcons.box_seam,
              used: _counts['products'] ?? 0,
              limit: isPaid ? null : profile.productsLimit,
              color: _deriveColor(cs.primary, 0.7),
            ),
            const SizedBox(height: 12),
            _UsageBar(
              label: 'Obras',
              icon: BootstrapIcons.building,
              used: _counts['works'] ?? 0,
              limit: isPaid ? null : profile.worksLimit,
              color: _deriveColor(cs.primary, 0.9),
            ),
            const SizedBox(height: 12),
            _UsageBar(
              label: 'Bitacoras',
              icon: BootstrapIcons.journal_text,
              used: _counts['maintenanceLogs'] ?? 0,
              limit: isPaid ? null : profile.maintenanceLogsLimit,
              color: _deriveColor(cs.primary, 1.1),
            ),
          ],
        );
      },
    );
  }
}

/// Deriva una variación de color a partir del accent principal.
///
/// [hueShift] desplaza el matiz entre -0.3 y +0.3 para crear
/// variaciones distinguibles pero coherentes con el acento del usuario.
Color _deriveColor(Color base, double hueShift) {
  final hsl = HSLColor.fromColor(base);
  return hsl.withHue((hsl.hue + hueShift * 360) % 360).toColor();
}

/// Barra individual de consumo de un recurso.
class _UsageBar extends StatelessWidget {
  final String label;
  final IconData icon;
  final int used;
  final int? limit;
  final Color color;

  const _UsageBar({
    required this.label,
    required this.icon,
    required this.used,
    required this.limit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isUnlimited = limit == null || limit! > 9999;
    final percentage = isUnlimited ? 0.0 : (used / limit!).clamp(0.0, 1.0);
    final isNearLimit = !isUnlimited && percentage >= 0.8;
    final isOverLimit = !isUnlimited && percentage >= 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: cs.onSurface,
                ),
              ),
            ),
            Text(
              isUnlimited
                  ? '$used usados'
                  : '$used / $limit',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isOverLimit ? Colors.red : isNearLimit ? Colors.orange : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (!isUnlimited) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(
                isOverLimit ? Colors.red : isNearLimit ? Colors.orange : color,
              ),
            ),
          ),
        ] else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: 0,
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.05),
              valueColor: AlwaysStoppedAnimation<Color>(color.withValues(alpha: 0.3)),
            ),
          ),
        ],
      ],
    );
  }
}
