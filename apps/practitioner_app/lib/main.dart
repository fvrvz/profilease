import 'package:flutter/material.dart';
import 'screens/account_hub_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/appointments_screen.dart';
import 'screens/availability_screen.dart';
import 'screens/login_screen.dart';
import 'screens/services_screen.dart';
import 'services/notification_service.dart';
import 'services/portal_state.dart';
import 'ui/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  final state = PortalState();
  await state.restoreSession();
  runApp(PractitionerApp(state: state));
}

class PractitionerApp extends StatelessWidget {
  final PortalState state;

  const PractitionerApp({super.key, required this.state});

  Color _accentForTheme(String? theme) {
    switch (theme) {
      case 'medical-teal':
        return const Color(0xFF0D9488);
      case 'academic-indigo':
        return const Color(0xFF4F46E5);
      case 'warm-amber':
        return const Color(0xFFD97706);
      case 'emerald-care':
        return const Color(0xFF059669);
      case 'crimson-bold':
        return const Color(0xFFE11D48);
      default:
        return const Color(0xFF2563EB);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final accent = _accentForTheme(state.profile?.theme);
        return MaterialApp(
          title: 'Profilease Practitioner',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(accent, brightness: Brightness.light),
          darkTheme: buildAppTheme(accent, brightness: Brightness.dark),
          themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: state.isAuthenticated
              ? PortalShell(state: state)
              : LoginScreen(state: state),
        );
      },
    );
  }
}

class PortalShell extends StatefulWidget {
  final PortalState state;

  const PortalShell({super.key, required this.state});

  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends State<PortalShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.state.profile;
    final cs = Theme.of(context).colorScheme;
    final pending = widget.state.appointments.where((a) => a.status == 'pending').length;
    final initials = (p?.name.isNotEmpty ?? false) ? p!.name[0].toUpperCase() : 'P';

    final pages = [
      AppointmentsScreen(state: widget.state),
      AnalyticsScreen(state: widget.state),
      ServicesScreen(state: widget.state),
      AvailabilityScreen(state: widget.state),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const BrandLogo(size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p?.name ?? 'Practitioner Portal',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    p?.headline.isNotEmpty == true ? p!.headline : 'Profilease Portal',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Appointments',
            onPressed: () => widget.state.refreshAppointments(notifyNew: true),
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => AccountHubScreen(state: widget.state)),
              ),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: cs.primary.withValues(alpha: 0.14),
                backgroundImage:
                    (p?.avatarUrl.isNotEmpty ?? false) ? NetworkImage(p!.avatarUrl) : null,
                child: (p?.avatarUrl.isEmpty ?? true)
                    ? Text(initials, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cs.primary))
                    : null,
              ),
            ),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.25))),
          ),
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: pending > 0,
                  label: Text('$pending'),
                  child: const Icon(Icons.calendar_month_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: pending > 0,
                  label: Text('$pending'),
                  child: const Icon(Icons.calendar_month),
                ),
                label: 'Bookings',
              ),
              const NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart_rounded),
                label: 'Analytics',
              ),
              const NavigationDestination(
                icon: Icon(Icons.medical_services_outlined),
                selectedIcon: Icon(Icons.medical_services),
                label: 'Services',
              ),
              const NavigationDestination(
                icon: Icon(Icons.schedule_outlined),
                selectedIcon: Icon(Icons.schedule),
                label: 'Hours',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
