import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'package:barakahrannaghor/src/middleware/app_route_observer.dart';
import 'package:barakahrannaghor/src/routing/global_navigator.dart';
import 'package:barakahrannaghor/src/routing/app_routes.dart';

import 'package:barakahrannaghor/src/features/rannaghor/presentation/screens/rannaghor_home_screen.dart';
import 'package:barakahrannaghor/src/features/rannaghor/presentation/screens/member_order_screen.dart';
import 'package:barakahrannaghor/src/features/rannaghor/presentation/screens/chef_board_screen.dart';
import 'package:barakahrannaghor/src/features/rannaghor/presentation/screens/admin_panel_screen.dart';
import 'package:barakahrannaghor/src/shared/widgets/ui/ui_showcase_screen.dart';

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppRoutes.home,
  observers: <NavigatorObserver>[AppRouteObserver()],
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const RannaghorHomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.order,
      name: 'order',
      builder: (context, state) => const MemberOrderScreen(),
    ),
    GoRoute(
      path: AppRoutes.chef,
      name: 'chef',
      builder: (context, state) => const ChefBoardScreen(),
    ),
    GoRoute(
      path: AppRoutes.admin,
      name: 'admin',
      builder: (context, state) => const AdminPanelScreen(),
    ),
    if (kDebugMode)
      GoRoute(
        path: AppRoutes.uiShowcase,
        name: 'uiShowcase',
        builder: (context, state) => const UiShowcaseScreen(),
      ),
  ],
);
