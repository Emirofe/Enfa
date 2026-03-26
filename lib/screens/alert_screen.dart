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
    final medName = event?.title ?? 'Evento';
    final medDose = event?.dose ?? event?.location ?? event?.description ?? '';
    final medImage = event?.imagePath;
    final eventType = event?.type ?? EventType.medication;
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
              ? _buildConfirmedView(isDarkMode, eventType)
              : _buildAlertView(medName, medDose, medImage, isDarkMode, eventType),
        ),
      ),
    );
  }

  Widget _buildAlertView(
    String medName,
    String medDose,
    String? medImage,
    bool isDarkMode,
    EventType eventType,
  ) {
    // Textos según tipo
    final reminderTitle = switch (eventType) {
      EventType.medication => 'Hora de tu medicamento',
      EventType.appointment => 'Tienes una cita médica',
      EventType.activity => 'Hora de tu actividad',
      EventType.other => 'Recordatorio',
    };
    final confirmLabel = switch (eventType) {
      EventType.medication => 'Ya lo tomé',
      EventType.appointment => 'Listo',
      EventType.activity => 'Listo',
      EventType.other => 'Listo',
    };
    final typeIcon = switch (eventType) {
      EventType.medication => Icons.medication_rounded,
      EventType.appointment => Icons.local_hospital_rounded,
      EventType.activity => Icons.directions_walk_rounded,
      EventType.other => Icons.event_rounded,
    };
    final typeColor = switch (eventType) {
      EventType.medication => AppTheme.accentOrange,
      EventType.appointment => const Color(0xFF5DADE2),
      EventType.activity => AppTheme.confirmGreen,
      EventType.other => AppTheme.textMuted,
    };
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
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: AppTheme.orangeGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentOrange.withValues(alpha: 0.5),
                    blurRadius: 25,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: Colors.white,
                size: 45,
              ),
            ),
        ),

        const SizedBox(height: 20),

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
                  fontSize: 28,
                  color: isDarkMode
                      ? AppTheme.accentOrange
                      : AppTheme.accentOrange,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                reminderTitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 20,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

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
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      image: DecorationImage(
                        image: FileImage(File(medImage)),
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                else
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      typeIcon,
                      color: typeColor,
                      size: 38,
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  medName,
                  style: Theme.of(
                    context,
                  ).textTheme.displayMedium?.copyWith(fontSize: 22),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  medDose,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: isDarkMode ? AppTheme.textLight : AppTheme.textMuted,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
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
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Botones de acción
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: LargeButton(
            label: confirmLabel,
            icon: Icons.check_circle_rounded,
            onPressed: () => _markAsCompleted(),
            gradientColors: AppTheme.orangeGradient.colors,
            shadow: [
              BoxShadow(
                color: AppTheme.accentOrange.withValues(alpha: 0.4),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
            height: 60,
          ),
        ),

        const SizedBox(height: 12),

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
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            height: 54,
          ),
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildConfirmedView(bool isDarkMode, EventType eventType) {
    final confirmedLabel = switch (eventType) {
      EventType.medication => 'Medicamento registrado',
      EventType.appointment => 'Cita confirmada',
      EventType.activity => 'Actividad completada',
      EventType.other => 'Evento completado',
    };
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
              confirmedLabel,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50),
              child: LargeButton(
                label: 'Volver',
                onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
