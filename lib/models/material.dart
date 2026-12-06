/// Material Class (report section 2.1.2) — table `materials` (Table 4).
///
/// A household waste material that can be reused in projects.
/// `name` is the specific item (e.g. "Plastic Bottle"),
/// `type` is its general category (e.g. "Plastic").
///
/// NOTE for screens: Flutter also has a widget called `Material`.
/// Import this file with a prefix to avoid the name clash:
///   import '../models/material.dart' as model;
///   List<model.Material> materials = ...
class Material {
  final int? materialId;
  final String name;
  final String type;
  final String measurementUnit; // e.g. "piece", "jar", "sheet"

  const Material({
    this.materialId,
    required this.name,
    required this.type,
    required this.measurementUnit,
  });

  factory Material.fromMap(Map<String, dynamic> map) {
    return Material(
      materialId: map['material_id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      measurementUnit: map['measurement_unit'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (materialId != null) 'material_id': materialId,
      'name': name,
      'type': type,
      'measurement_unit': measurementUnit,
    };
  }

  Material copyWith({
    int? materialId,
    String? name,
    String? type,
    String? measurementUnit,
  }) {
    return Material(
      materialId: materialId ?? this.materialId,
      name: name ?? this.name,
      type: type ?? this.type,
      measurementUnit: measurementUnit ?? this.measurementUnit,
    );
  }

  @override
  String toString() => 'Material($materialId, $name, $type)';
}
