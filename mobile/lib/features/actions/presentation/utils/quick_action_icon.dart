import 'package:flutter/material.dart';

IconData quickActionIcon(String? iconName) {
  switch (iconName) {
    case 'profile':
      return Icons.person;
    case 'coins':
      return Icons.monetization_on;
    case 'activities':
      return Icons.check_circle;
    case 'questions':
      return Icons.quiz;
    case 'wellness':
      return Icons.favorite;
    case 'map':
      return Icons.map;
    case 'news':
      return Icons.article;
    case 'chat':
      return Icons.chat_bubble_rounded;
    default:
      return Icons.arrow_forward_ios;
  }
}

