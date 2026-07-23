/// Representa el perfil de la empresa que emite las cotizaciones.
///
/// Almacena informacion corporativa como nombre, RUT, direccion y contacto.
class CompanyProfile {
  /// Nombre de la empresa.
  final String name;

  /// Rol Unico Tributario (RUT) de la empresa.
  final String rut;

  /// Direccion fisica de la oficina principal.
  final String address;

  /// Giro o actividad economica de la empresa.
  final String giro;

  /// Comuna de la empresa.
  final String comuna;

  /// Ciudad de la empresa.
  final String city;

  /// Telefono de contacto de la empresa.
  final String phone;

  /// Correo electronico corporativo.
  final String email;

  /// URL del logo de la empresa almacenado en la nube (ej. Supabase Storage).
  final String? logoUrl;

  /// Ruta local del archivo del logo en el dispositivo.
  final String? localLogoPath;

  /// Indica si la empresa tiene cargada una firma digital.
  final bool hasDigitalSignature;

  /// Ruta local al archivo de la firma digital (.p12).
  final String? digitalSignaturePath;

  /// Contrasena (mock) de la firma digital.
  final String? digitalSignaturePassword;

  /// Nivel de suscripcion: free, pro o enterprise.
  final String plan;

  /// Fecha de vencimiento del plan. null = sin vencimiento.
  final DateTime? planExpiresAt;

  /// Cotizaciones usadas este mes.
  final int quotesUsedThisMonth;

  /// Limite mensual de cotizaciones.
  final int quotesLimit;

  /// Limite total de clientes.
  final int clientsLimit;

  /// Limite total de productos.
  final int productsLimit;

  /// Limite total de obras.
  final int worksLimit;

  /// Limite total de bitacoras de mantenimiento.
  final int maintenanceLogsLimit;

  /// Crea una nueva instancia de [CompanyProfile].
  CompanyProfile({
    required this.name,
    required this.rut,
    required this.address,
    required this.giro,
    required this.comuna,
    required this.city,
    required this.phone,
    required this.email,
    this.logoUrl,
    this.localLogoPath,
    this.hasDigitalSignature = false,
    this.digitalSignaturePath,
    this.digitalSignaturePassword,
    this.plan = 'free',
    this.planExpiresAt,
    this.quotesUsedThisMonth = 0,
    this.quotesLimit = 10,
    this.clientsLimit = 20,
    this.productsLimit = 30,
    this.worksLimit = 0,
    this.maintenanceLogsLimit = 0,
  });

  /// Plan efectivo considerando vencimiento.
  ///
  /// Si el plan tiene fecha de vencimiento y ya paso, se trata como 'free'.
  String get effectivePlan {
    if (planExpiresAt == null) return plan;
    return planExpiresAt!.isBefore(DateTime.now()) ? 'free' : plan;
  }

  /// Indica si el plan activo es el gratuito.
  bool get isFree => effectivePlan == 'free';

  /// Indica si el plan activo es Pro o Enterprise.
  bool get isPaid => effectivePlan == 'pro' || effectivePlan == 'enterprise';

  /// Indica si el plan activo es Enterprise.
  bool get isEnterprise => effectivePlan == 'enterprise';

  /// Indica si el plan original vencio (no considera degradacion logica).
  bool get isExpired {
    if (planExpiresAt == null) return false;
    return planExpiresAt!.isBefore(DateTime.now());
  }

  /// Crea una instancia de [CompanyProfile] a partir de un [Map] (JSON).
  factory CompanyProfile.fromJson(Map<String, dynamic> json) {
    return CompanyProfile(
      name: json['name'] as String? ?? '',
      rut: json['rut'] as String? ?? '',
      address: json['address'] as String? ?? '',
      giro: json['giro'] as String? ?? '',
      comuna: json['comuna'] as String? ?? '',
      city: json['city'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      logoUrl: json['logo_url'] as String?,
      localLogoPath: json['local_logo_path'] as String?,
      hasDigitalSignature: json['has_digital_signature'] as bool? ?? false,
      digitalSignaturePath: json['digital_signature_path'] as String?,
      digitalSignaturePassword: json['digital_signature_password'] as String?,
      plan: json['plan'] as String? ?? 'free',
      planExpiresAt: json['plan_expires_at'] != null
          ? DateTime.parse(json['plan_expires_at'] as String)
          : null,
      quotesUsedThisMonth: json['quotes_used_this_month'] as int? ?? 0,
      quotesLimit: json['quotes_limit'] as int? ?? 10,
      clientsLimit: json['clients_limit'] as int? ?? 20,
      productsLimit: json['products_limit'] as int? ?? 30,
      worksLimit: json['works_limit'] as int? ?? 0,
      maintenanceLogsLimit: json['maintenance_logs_limit'] as int? ?? 0,
    );
  }

  /// Convierte la instancia de [CompanyProfile] a un [Map] para serializacion.
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'rut': rut,
      'address': address,
      'giro': giro,
      'comuna': comuna,
      'city': city,
      'phone': phone,
      'email': email,
      'logo_url': logoUrl,
      'local_logo_path': localLogoPath,
      'has_digital_signature': hasDigitalSignature,
      'digital_signature_path': digitalSignaturePath,
      'digital_signature_password': digitalSignaturePassword,
      'plan': plan,
      'plan_expires_at': planExpiresAt?.toIso8601String(),
      'quotes_used_this_month': quotesUsedThisMonth,
      'quotes_limit': quotesLimit,
      'clients_limit': clientsLimit,
      'products_limit': productsLimit,
      'works_limit': worksLimit,
      'maintenance_logs_limit': maintenanceLogsLimit,
    };
  }

  /// Crea una copia de la instancia actual con algunos campos modificados.
  CompanyProfile copyWith({
    String? name,
    String? rut,
    String? address,
    String? giro,
    String? comuna,
    String? city,
    String? phone,
    String? email,
    String? logoUrl,
    String? localLogoPath,
    bool? hasDigitalSignature,
    String? digitalSignaturePath,
    String? digitalSignaturePassword,
    String? plan,
    DateTime? planExpiresAt,
    int? quotesUsedThisMonth,
    int? quotesLimit,
    int? clientsLimit,
    int? productsLimit,
    int? worksLimit,
    int? maintenanceLogsLimit,
  }) {
    return CompanyProfile(
      name: name ?? this.name,
      rut: rut ?? this.rut,
      address: address ?? this.address,
      giro: giro ?? this.giro,
      comuna: comuna ?? this.comuna,
      city: city ?? this.city,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      logoUrl: logoUrl ?? this.logoUrl,
      localLogoPath: localLogoPath ?? this.localLogoPath,
      hasDigitalSignature: hasDigitalSignature ?? this.hasDigitalSignature,
      digitalSignaturePath: digitalSignaturePath ?? this.digitalSignaturePath,
      digitalSignaturePassword:
          digitalSignaturePassword ?? this.digitalSignaturePassword,
      plan: plan ?? this.plan,
      planExpiresAt: planExpiresAt ?? this.planExpiresAt,
      quotesUsedThisMonth: quotesUsedThisMonth ?? this.quotesUsedThisMonth,
      quotesLimit: quotesLimit ?? this.quotesLimit,
      clientsLimit: clientsLimit ?? this.clientsLimit,
      productsLimit: productsLimit ?? this.productsLimit,
      worksLimit: worksLimit ?? this.worksLimit,
      maintenanceLogsLimit: maintenanceLogsLimit ?? this.maintenanceLogsLimit,
    );
  }
}
