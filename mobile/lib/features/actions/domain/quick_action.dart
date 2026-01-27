class QuickAction {
  const QuickAction({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon,
    required this.targetRoute,
    required this.allowedRoles,
    required this.orderIndex,
    required this.active,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? icon;
  final String targetRoute;
  final String allowedRoles;
  final int orderIndex;
  final bool active;

  factory QuickAction.fromJson(Map<String, dynamic> json) {
    return QuickAction(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      icon: json['icon'] as String?,
      targetRoute: json['target_route'] as String? ?? '/',
      allowedRoles: json['allowed_roles'] as String? ?? '',
      orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
      active: json['active'] as bool? ?? true,
    );
  }
}

