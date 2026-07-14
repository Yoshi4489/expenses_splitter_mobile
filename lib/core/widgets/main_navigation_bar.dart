import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum MainDestination { home, groups, invitations, account }

class MainNavigationBar extends StatelessWidget {
  const MainNavigationBar({super.key, required this.selected});

  final MainDestination selected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selected.index,
      onDestinationSelected: (index) {
        final destination = MainDestination.values[index];
        if (destination == selected) return;
        context.goNamed(switch (destination) {
          MainDestination.home => 'dashboard',
          MainDestination.groups => 'groups',
          MainDestination.invitations => 'invitations',
          MainDestination.account => 'account',
        });
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.groups_outlined),
          selectedIcon: Icon(Icons.groups),
          label: 'Groups',
        ),
        NavigationDestination(
          icon: Icon(Icons.mail_outline),
          selectedIcon: Icon(Icons.mail),
          label: 'Invites',
        ),
        NavigationDestination(
          icon: Icon(Icons.account_circle_outlined),
          selectedIcon: Icon(Icons.account_circle),
          label: 'Account',
        ),
      ],
    );
  }
}
