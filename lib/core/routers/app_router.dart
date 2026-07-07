import 'package:expenses_splitter/features/auth/screens/sign_in_screen.dart';
import 'package:expenses_splitter/features/auth/screens/sign_up_screen.dart';
import 'package:expenses_splitter/features/dashboard/screens/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final router = GoRouter(
  initialLocation: "/sign-in",
  routes: [
    GoRoute(
      path: "/",
      name: "dashboard",
      builder: (BuildContext context, GoRouterState state) {
        return HomeScreen();
      },
    ),
    GoRoute(
      path: "/sign-in",
      name: "sign-in",
      builder: (BuildContext context, GoRouterState state) {
        return SignInScreen();
      },
    ),
    GoRoute(
      path: "/sign-up",
      name: "sign-up",
      builder: (BuildContext context, GoRouterState state) {
        return SignUpScreen();
      },
    ),
  ],
);
