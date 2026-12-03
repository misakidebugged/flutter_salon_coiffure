import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/rendezvous_page.dart';
import 'pages/services_page.dart';
import 'pages/coiffeurs_page.dart';
import 'pages/clients_page.dart';
import 'models/user.dart';

void main() {
  runApp(const SalonApp());
}

class SalonApp extends StatelessWidget {
  const SalonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Salon de Coiffure',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

/// Decides: login screen, or the app shell?
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<void> _initFuture;

  @override
  void initState() {
    super.initState();
    // Load the persisted token (if any) once on startup
    _initFuture = ApiService.instance.loadToken();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (ApiService.instance.isLoggedIn) {
          return const HomeShell();
        }
        return const LoginPage();
      },
    );
  }
}

/// The logged-in app: bottom navigation filtered by role.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  // Define all possible tabs, then filter by role.
  // Each entry: (label, icon, builder)
  List<_Tab> _tabsForRole(String role) {
    final all = <_Tab>[
      _Tab('Tableau de bord', Icons.dashboard, const DashboardPage()),
      _Tab('Rendez-vous', Icons.calendar_month, const RendezvousPage()),
      _Tab('Services', Icons.content_cut, const ServicesPage()),
      _Tab('Coiffeurs', Icons.people, const CoiffeursPage()),
      _Tab('Clients', Icons.loyalty, const ClientsPage()),
    ];

    switch (role) {
      case 'admin':
        return all;
      case 'coiffeur':
        // Coiffeur sees dashboard + their rendez-vous only
        return [all[0], all[1]];
      case 'client':
      default:
        // Client sees catalog + their bookings
        return [all[1], all[2]];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Note: to know the role here we'd normally store the user after login.
    // For simplicity we read it from the /me endpoint once. In a bigger app,
    // you'd put the User in a state object or InheritedWidget.
    return FutureBuilder<User>(
      future: ApiService.instance.me(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data!;
        final tabs = _tabsForRole(user.role);

        // Guard against role switching reducing the tab count
        if (_index >= tabs.length) _index = 0;

        return Scaffold(
          appBar: AppBar(
            title: Text(tabs[_index].label),
            actions: [
              IconButton(
                tooltip: 'Déconnexion',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await ApiService.instance.logout();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
          body: tabs[_index].page,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _index,
            onTap: (i) => setState(() => _index = i),
            type: BottomNavigationBarType.fixed,
            items: tabs
                .map((t) => BottomNavigationBarItem(
                      icon: Icon(t.icon),
                      label: t.label,
                    ))
                .toList(),
          ),
        );
      },
    );
  }
}

class _Tab {
  final String label;
  final IconData icon;
  final Widget page;
  _Tab(this.label, this.icon, this.page);
}