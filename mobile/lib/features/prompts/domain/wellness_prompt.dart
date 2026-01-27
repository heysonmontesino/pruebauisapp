class WellnessPrompt {
  const WellnessPrompt({
    required this.id,
    required this.title,
    this.description,
    required this.options,
    required this.screen,
    required this.frequency,
    required this.active,
  });

  final String id;
  final String title;
  final String? description;
  final List<String> options;
  final String screen;
  final String frequency;
  final bool active;

  factory WellnessPrompt.fromJson(Map<String, dynamic> json) {
    return WellnessPrompt(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      options: (json['options'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
      screen: json['screen'] as String? ?? 'home',
      frequency: json['frequency'] as String? ?? 'once',
      active: json['active'] as bool? ?? false,
    );
  }
}

