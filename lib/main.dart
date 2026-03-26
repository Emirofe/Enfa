import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/theme.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/add_medication_screen.dart';
import 'screens/alert_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/manage_events_screen.dart';
import 'models/event.dart';
import 'services/notification_service.dart';
import 'providers/providers.dart';

import 'screens/onboarding_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);
  await NotificationService().initialize();
  runApp(const ProviderScope(child: KuidiaApp()));
}

class KuidiaApp extends ConsumerWidget {
  const KuidiaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final isDarkMode = settingsAsync.valueOrNull?.darkMode ?? false;
    final isHighContrast = settingsAsync.valueOrNull?.highContrast ?? false;
    final fontScale = settingsAsync.valueOrNull?.fontSize ?? 1.0;

    ThemeData appTheme;
    if (isDarkMode) {
      appTheme = isHighContrast ? AppTheme.highContrastDarkTheme : AppTheme.darkTheme;
    } else {
      appTheme = isHighContrast ? AppTheme.highContrastLightTheme : AppTheme.lightTheme;
    }

    return MaterialApp(
      title: 'Kuidia',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const AppEntry(),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(0.85 + (fontScale * 0.3)),
          ),
          child: child!,
        );
      },
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/scan':
            return _pageRoute(const ScanScreen());
          case '/add':
            final event = settings.arguments as AgendaEvent?;
            return _pageRoute(AddMedicationScreen(prefillEvent: event));
          case '/alert':
            final event = settings.arguments as AgendaEvent?;
            return _pageRoute(AlertScreen(event: event));
          case '/settings':
            return _pageRoute(const SettingsScreen());
          default:
            return null;
        }
      },
    );
  }

  PageRouteBuilder _pageRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final tween = Tween(
          begin: const Offset(0.0, 0.05),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOut));
        final fadeTween = Tween(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeIn));
        return FadeTransition(
          opacity: animation.drive(fadeTween),
          child: SlideTransition(
            position: animation.drive(tween),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 350),
    );
  }
}

class AppEntry extends ConsumerStatefulWidget {
  const AppEntry({super.key});

  @override
  ConsumerState<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends ConsumerState<AppEntry> {
  bool _showSplash = true;
  bool? _showOnboarding;

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);

    // Mientras carga los settings, mostrar splash
    if (settingsAsync.isLoading) {
      return SplashScreen(onFinished: () {});
    }

    final onboardingDone = settingsAsync.valueOrNull?.onboardingCompleted ?? false;

    // Primera vez: decidir onboarding
    _showOnboarding ??= !onboardingDone;

    if (_showOnboarding!) {
      return OnboardingScreen(
        onFinished: () => setState(() {
          _showOnboarding = false;
          _showSplash = false;
        }),
      );
    }

    if (_showSplash) {
      return SplashScreen(
        onFinished: () => setState(() => _showSplash = false),
      );
    }
    
    // Si viene de onboarding, empezar en Escanear (índice 1). Si no, Inicio (0).
    return MainNavigation(initialIndex: onboardingDone ? 0 : 1);
  }
}

class MainNavigation extends ConsumerStatefulWidget {
  final int initialIndex;

  const MainNavigation({super.key, this.initialIndex = 0});

  @override
  ConsumerState<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends ConsumerState<MainNavigation>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _navController;
  late Animation<double> _navSlide;

  final List<Widget> _pages = const [
    HomeScreen(),
    ScanScreen(),
    ManageEventsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _navController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();
    _navSlide = Tween<double>(
      begin: 80,
      end: 0,
    ).animate(CurvedAnimation(parent: _navController, curve: Curves.easeOut));

    // Configurar callback de notificaciones
    NotificationService.onNotificationTap = (eventId) async {
      if (eventId != null && mounted) {
        final db = ref.read(databaseProvider);
        final event = await db.getEventById(eventId);
        if (event != null && mounted) {
          Navigator.pushNamed(context, '/alert', arguments: event);
        }
      }
    };
  }

  @override
  void dispose() {
    _navController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _pages[_currentIndex],
      ),
      extendBody: true,
      floatingActionButton: _buildFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: AnimatedBuilder(
        animation: _navController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _navSlide.value),
            child: child,
          );
        },
        child: _buildBottomNav(context),
      ),
    );
  }

  Widget _buildFAB() {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        gradient: AppTheme.orangeGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accentOrange.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/add'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: const Icon(Icons.add_rounded, size: 36),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      height: 85 + bottomPadding,
      padding: EdgeInsets.only(bottom: bottomPadding),
      decoration: BoxDecoration(
        color: isDarkMode ? AppTheme.primaryMid : AppTheme.cardWhite,
        border: Border(
          top: BorderSide(
            color: isDarkMode
                ? Colors.white.withValues(alpha: 0.06)
                : AppTheme.borderLight,
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home_rounded, 'Inicio', 0, isDarkMode),
          _navItem(Icons.document_scanner_rounded, 'Escanear', 1, isDarkMode),
          const SizedBox(width: 60),
          _navItem(Icons.edit_note_rounded, 'Editar', 2, isDarkMode),
          _navItem(Icons.settings_rounded, 'Ajustes', 3, isDarkMode),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index, bool isDarkMode) {
    final isSelected = _currentIndex == index;
    final defaultColor = isDarkMode
        ? AppTheme.textMuted
        : AppTheme.textMutedLight;

    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 70,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.accentOrange.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppTheme.accentOrange : defaultColor,
                size: 28,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppTheme.accentOrange : defaultColor,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
