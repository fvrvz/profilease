import 'package:flutter/material.dart';
import 'screens/account_hub_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/appointments_screen.dart';
import 'screens/availability_screen.dart';
import 'screens/login_screen.dart';
import 'screens/services_screen.dart';
import 'services/background_monitor_service.dart';
import 'services/notification_service.dart';
import 'services/portal_state.dart';
import 'ui/app_theme.dart';
import 'ui/shadcn_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  await BackgroundMonitorService.init();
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
          title: 'ProfilEase Desk',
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

class _PortalShellState extends State<PortalShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.state.refreshAppointments(notifyNew: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.profile;
    final s = ShadThemeData.of(context);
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
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: s.textPrimary),
                  ),
                  Text(
                    p?.headline.isNotEmpty == true ? p!.headline : 'Profilease Portal',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: s.textMuted),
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
            icon: Icon(Icons.refresh_rounded, size: 20, color: s.textSecondary),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14, left: 2),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => AccountHubScreen(state: widget.state)),
              ),
              child: ShadAvatar(
                imageUrl: p?.avatarUrl,
                initials: initials,
                size: 34,
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: ShadBottomNav(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: [
          ShadNavItem(
            icon: Icons.calendar_month_outlined,
            activeIcon: Icons.calendar_month_rounded,
            label: 'Bookings',
            badgeCount: pending,
          ),
          const ShadNavItem(
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
            label: 'Analytics',
          ),
          const ShadNavItem(
            icon: Icons.medical_services_outlined,
            activeIcon: Icons.medical_services_rounded,
            label: 'Services',
          ),
          const ShadNavItem(
            icon: Icons.schedule_outlined,
            activeIcon: Icons.schedule_rounded,
            label: 'Hours',
          ),
        ],
      ),
    );
  }
}
