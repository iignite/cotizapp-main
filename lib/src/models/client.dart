/// Representa a un cliente en el sistema.
///
/// Contiene información básica de contacto y facturación del cliente.
class Client {
  /// Identificador único del cliente en la base de datos.
  final String? id;

  /// Nombre o razón social del cliente.
  final String name;

  /// Rol Único Tributario (RUT) del cliente (opcional).
  final String? rut;

  /// Giro o actividad comercial del cliente (opcional).
  final String? giro;

  /// Dirección física del cliente.
  final String address;

  /// Comuna del cliente (opcional).
  final String? comuna;

  /// Ciudad del cliente (opcional).
  final String? city;

  /// Número de teléfono de contacto.
  final String phone;

  /// Correo electrónico de contacto (opcional).
  final String? email;

  /// Crea una nueva instancia de [Client].
  Client({
    this.id,
    required this.name,
    this.rut,
    this.giro,
    required this.address,
    this.comuna,
    this.city,
    required this.phone,
    this.email,
  });

  /// Alias de compatibilidad para código que usa `fromFirestore`.
  factory Client.fromFirestore(Map<String, dynamic> json, String documentId) {
    return Client(
      id: documentId,
      name: json['name'] as String,
      rut: json['rut'] as String?,
      giro: json['giro'] as String?,
      address: json['address'] as String,
      comuna: json['comuna'] as String?,
      city: json['city'] as String?,
      phone: json['phone'] as String,
      email: json['email'] as String?,
    );
  }

  /// Alias de compatibilidad para código que usa `toFirestore`.
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'rut': rut,
      'giro': giro,
      'address': address,
      'comuna': comuna,
      'city': city,
      'phone': phone,
      'email': email,
    };
  }

  /// Crea una instancia de [Client] a partir de un [Map] JSON (usado en snapshots de facturación).
  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id'] as String?,
      name: json['name'] as String? ?? '',
      rut: json['rut'] as String?,
      giro: json['giro'] as String?,
      address: json['address'] as String? ?? '',
      comuna: json['comuna'] as String?,
      city: json['city'] as String?,
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
    );
  }

  /// Convierte la instancia de [Client] a un [Map] JSON.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'rut': rut,
      'giro': giro,
      'address': address,
      'comuna': comuna,
      'city': city,
      'phone': phone,
      'email': email,
    };
  }
}
