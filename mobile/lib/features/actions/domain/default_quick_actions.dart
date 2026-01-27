import '../../../core/router/routes.dart';
import 'quick_action.dart';

const defaultQuickActions = [
  QuickAction(
    id: 'home',
    title: 'Inicio',
    subtitle: null,
    icon: 'chat',
    targetRoute: AppRoutes.home,
    allowedRoles: '',
    orderIndex: 0,
    active: true,
  ),
  QuickAction(
    id: 'profile',
    title: 'Perfil',
    subtitle: null,
    icon: 'profile',
    targetRoute: AppRoutes.profile,
    allowedRoles: '',
    orderIndex: 1,
    active: true,
  ),
  QuickAction(
    id: 'coins',
    title: 'Mis coins',
    subtitle: null,
    icon: 'coins',
    targetRoute: AppRoutes.coins,
    allowedRoles: '',
    orderIndex: 2,
    active: true,
  ),
  QuickAction(
    id: 'questions',
    title: 'Sistema de preguntas',
    subtitle: null,
    icon: 'questions',
    targetRoute: AppRoutes.questions,
    allowedRoles: '',
    orderIndex: 3,
    active: true,
  ),
  QuickAction(
    id: 'map',
    title: 'Mapa interactivo',
    subtitle: null,
    icon: 'map',
    targetRoute: AppRoutes.map,
    allowedRoles: '',
    orderIndex: 4,
    active: true,
  ),
];

