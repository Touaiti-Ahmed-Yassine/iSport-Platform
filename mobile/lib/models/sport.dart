/// Sport renvoyé par GET /api/sports (même contrat que le web).
class Sport {
  final int id;
  final String name;

  const Sport({required this.id, required this.name});

  factory Sport.fromJson(Map<String, dynamic> json) {
    return Sport(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}
