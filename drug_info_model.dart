class DrugInfo {
  final String brandName;
  final String genericName;
  final String purpose;
  final String indicationsAndUsage;
  final String warnings;
  final String adverseReactions;
  final String contraindications;

  DrugInfo({
    required this.brandName,
    required this.genericName,
    required this.purpose,
    required this.indicationsAndUsage,
    required this.warnings,
    required this.adverseReactions,
    required this.contraindications,
  });

  factory DrugInfo.fromJson(Map<String, dynamic> json) {
    final result = json['results'][0];
    final openfda = result['openfda'] ?? {};

    String getText(dynamic field) {
      if (field is List && field.isNotEmpty) {
        return field[0] ?? 'Informasi tidak tersedia';
      }
      return 'Informasi tidak tersedia';
    }

    return DrugInfo(
      brandName: getText(openfda['brand_name']),
      genericName: getText(openfda['generic_name']),
      purpose: getText(result['purpose']),
      indicationsAndUsage: getText(result['indications_and_usage']),
      warnings: getText(result['warnings']),
      adverseReactions: getText(result['adverse_reactions']),
      contraindications: getText(result['contraindications']),
    );
  }
}
