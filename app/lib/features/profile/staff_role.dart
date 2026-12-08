/// Role of the person in the coaching staff (pure Dart, no dependencies).
enum StaffRole {
  headCoach('Primer entrenador'),
  assistantCoach('Segundo entrenador'),
  tacticalAnalyst('Analista táctico'),
  goalkeeperCoach('Entrenador de porteros'),
  fitnessCoach('Preparador físico');

  const StaffRole(this.label);
  final String label;

  static StaffRole? parse(String? name) {
    for (final r in values) {
      if (r.name == name) return r;
    }
    return null;
  }
}
