/// ProjectMaterial Class (report section 2.1.2) — table `project_materials`
/// (Table 5). Links a project to a material with the required quantity.
/// Primary key = (project_id, material_id).
class ProjectMaterial {
  final int projectId;
  final int materialId;
  final double requiredQuantity;

  // Filled only when read with a JOIN (DatabaseHelper.getProjectMaterials),
  // so the UI can show the material name without a second query.
  final String? materialName;
  final String? materialType;
  final String? measurementUnit;

  const ProjectMaterial({
    required this.projectId,
    required this.materialId,
    required this.requiredQuantity,
    this.materialName,
    this.materialType,
    this.measurementUnit,
  });

  factory ProjectMaterial.fromMap(Map<String, dynamic> map) {
    return ProjectMaterial(
      projectId: map['project_id'] as int,
      materialId: map['material_id'] as int,
      requiredQuantity: (map['required_quantity'] as num).toDouble(),
      materialName: map['name'] as String?,
      materialType: map['type'] as String?,
      measurementUnit: map['measurement_unit'] as String?,
    );
  }

  /// Table columns only.
  Map<String, dynamic> toMap() {
    return {
      'project_id': projectId,
      'material_id': materialId,
      'required_quantity': requiredQuantity,
    };
  }

  /// "2" instead of "2.0", but keeps "1.5".
  String get quantityText => requiredQuantity == requiredQuantity.roundToDouble()
      ? requiredQuantity.toInt().toString()
      : requiredQuantity.toString();

  @override
  String toString() =>
      'ProjectMaterial(project: $projectId, material: $materialId, qty: $requiredQuantity)';
}
