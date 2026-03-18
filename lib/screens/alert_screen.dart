import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../models/event.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';

class AlertScreen extends ConsumerStatefulWidget {
  final AgendaEvent? event;

  const AlertScreen({super.key, this.event});

  @override
  ConsumerState<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends ConsumerState<AlertScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulse;
  late Animation<double> _slideUp;
  late Animation<double> _fadeIn;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..forward();
    _slideUp = Tween<double>(
      begin: 50,
      end: 0,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));
    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _slideController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeIn),
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _markAsCompleted() async {
    final event = widget.event;
    if (event != null) {
      await ref.read(eventsProvider.notifier).markCompleted(event.id, true);
    }
    if (mounted) {
      setState(() => _confirmed = true);
    }
  }

  Future<void> _snooze() async {
    final event = widget.event;
    if (event != null) {
      await ref.read(eventsProvider.notifier).snoozeEvent(event);
    }
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final medName = event?.title ?? 'Metformina 500mg';
    final medDose = event?.dose ?? '1 tableta';
    final medImage = event?.imagePath;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: isDarkMode
            ? const BoxDecoration(gradient: AppTheme.primaryGradient)
            : BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
        child: SafeArea(
          child: _confirmed
              ? _buildConfirmedView(isDarkMode)
              : _buildAlertView(medName, medDose, medImage, isDarkMode),
        ),
      ),
    );
  }

  Widget _buildAlertView(
    String medName,
    String medDose,
    String? medImage,
    bool isDarkMode,
  ) {
    return Column(
      children: [
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.close_rounded,
                color: AppTheme.textMuted,
                size: 30,
              ),
            ),
          ),
        ),

        const Spacer(),

        // Campana con pulso
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Transform.scale(scale: _pulse.value, child: child);
          },
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
              ),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.alertYellow.withValues(alpha: 0.5),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: Colors.white,
              size: 55,
            ),
          ),
        ),

        const SizedBox(height: 30),

        AnimatedBuilder(
          animation: _slideController,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeIn.value,
              child: Transform.translate(
                offset: Offset(0, _slideUp.value),
                child: child,
              ),
            );
          },
          child: Column(
            children: [
              Text(
                '¡Recordatorio!',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 34,
                  color: isDarkMode
                      ? AppTheme.alertYellow
                      : const Color(0xFFE69A00),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Hora de tu medicamento',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 20,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 40),

        AnimatedBuilder(
          animation: _slideController,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeIn.value,
              child: Transform.translate(
                offset: Offset(0, _slideUp.value * 0.5),
                child: child,
              ),
            );
          },
          child: GlassCard(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                if (medImage != null && medImage.isNotEmpty)
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      image: DecorationImage(
                        image: FileImage(File(medImage)),
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                else
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppTheme.accentOrange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.medication_rounded,
                      color: AppTheme.accentOrange,
                      size: 45,
                    ),
                  ),
                const SizedBox(height: 20),
                Text(
                  medName,
                  style: Theme.of(
                    context,
                  ).textTheme.displayMedium?.copyWith(fontSize: 26),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  medDose,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: isDarkMode ? AppTheme.textLight : AppTheme.textMuted,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    TimeOfDay.now().format(context),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.accentOrange,
                      fontWeight: FontWeight.w600,
                      fontSize: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const Spacer(),

        // Botones de acción
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: LargeButton(
            label: 'Ya lo tomé',
            icon: Icons.check_circle_rounded,
            onPressed: () => _markAsCompleted(),
            gradientColors: [AppTheme.confirmGreen, AppTheme.confirmGreenDark],
            shadow: AppTheme.glowGreen,
            height: 70,
          ),
        ),

        const SizedBox(height: 14),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: LargeButton(
            label: 'Recordar en 10 min',
            onPressed: () => _snooze(),
            gradientColors: isDarkMode
                ? const [Color(0xFF2C4A66), Color(0xFF1E3044)]
                : const [Color(0xFF94A3B8), Color(0xFF64748B)],
            shadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            height: 64,
          ),
        ),

        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildConfirmedView(bool isDarkMode) {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 800),
        curve: Curves.elasticOut,
        builder: (context, value, child) {
          return Transform.scale(scale: value, child: child);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                gradient: AppTheme.greenGradient,
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.confirmGreen.withValues(alpha: 0.5),
                    blurRadius: 40,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 80,
              ),
            ),
            const SizedBox(height: 30),
            Text(
              '¡Excelente!',
              style: Theme.of(
                context,
              ).textTheme.displayLarge?.copyWith(fontSize: 36),
            ),
            const SizedBox(height: 12),
            Text(
              'Medicamento registrado',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50),
              child: LargeButton(
                label: 'Volver',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
