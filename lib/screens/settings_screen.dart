import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _emergencyController = TextEditingController();

  @override
  void dispose() {
    _emergencyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Container(
        decoration: isDarkMode
            ? const BoxDecoration(gradient: AppTheme.primaryGradient)
            : BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 24, 10),
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    Text(
                      'Ajustes',
                      style: Theme.of(context).textTheme.displayMedium,
                    ),
                  ],
                ),
              ),

              Expanded(
                child: settingsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.accentOrange,
                    ),
                  ),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (settings) => ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Profile section
                      _buildAnimatedItem(
                        0,
                        GlassCard(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            children: [
                              Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  gradient: AppTheme.orangeGradient,
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 38,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Usuario',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.displaySmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Mi perfil de salud',
                                      style: AppTheme.captionText.copyWith(
                                        color: isDarkMode
                                            ? null
                                            : AppTheme.textMutedLight,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppTheme.textMuted,
                                size: 28,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Accessibility
                      _buildAnimatedItem(1, _sectionTitle('Accesibilidad')),

                      // Font size
                      _buildAnimatedItem(
                        2,
                        GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.text_fields_rounded,
                                    color: AppTheme.accentOrange,
                                    size: 26,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Tamaño de texto',
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(fontSize: 18),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Text(
                                    'A',
                                    style: TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderThemeData(
                                        activeTrackColor: AppTheme.accentOrange,
                                        inactiveTrackColor: isDarkMode
                                            ? AppTheme.cardLight
                                            : AppTheme.borderLight,
                                        thumbColor: AppTheme.accentOrange,
                                        overlayColor: AppTheme.accentOrange
                                            .withValues(alpha: 0.2),
                                        trackHeight: 6,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 14,
                                        ),
                                      ),
                                      child: Slider(
                                        value: settings.fontSize,
                                        onChanged: (v) {
                                          ref
                                              .read(settingsProvider.notifier)
                                              .setFontSize(v);
                                        },
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'A',
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? AppTheme.textWhite
                                          : AppTheme.textMainLight,
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // High contrast
                      _buildAnimatedItem(
                        3,
                        _toggleTile(
                          icon: Icons.contrast_rounded,
                          label: 'Alto contraste',
                          value: settings.highContrast,
                          onChanged: (v) {
                            ref
                                .read(settingsProvider.notifier)
                                .setHighContrast(v);
                          },
                        ),
                      ),

                      const SizedBox(height: 16),
                      _buildAnimatedItem(4, _sectionTitle('Notificaciones')),

                      // Volume
                      _buildAnimatedItem(
                        5,
                        GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.volume_up_rounded,
                                    color: AppTheme.accentOrange,
                                    size: 26,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Volumen de alertas',
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(fontSize: 18),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.volume_mute_rounded,
                                    color: AppTheme.textMuted,
                                    size: 22,
                                  ),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderThemeData(
                                        activeTrackColor: AppTheme.confirmGreen,
                                        inactiveTrackColor: isDarkMode
                                            ? AppTheme.cardLight
                                            : AppTheme.borderLight,
                                        thumbColor: AppTheme.confirmGreen,
                                        overlayColor: AppTheme.confirmGreen
                                            .withValues(alpha: 0.2),
                                        trackHeight: 6,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 14,
                                        ),
                                      ),
                                      child: Slider(
                                        value: settings.volume,
                                        onChanged: (v) {
                                          ref
                                              .read(settingsProvider.notifier)
                                              .setVolume(v);
                                        },
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.volume_up_rounded,
                                    color: AppTheme.confirmGreen,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Vibration
                      _buildAnimatedItem(
                        6,
                        _toggleTile(
                          icon: Icons.vibration_rounded,
                          label: 'Vibración',
                          value: settings.vibration,
                          onChanged: (v) {
                            ref.read(settingsProvider.notifier).setVibration(v);
                          },
                        ),
                      ),

                      const SizedBox(height: 16),
                      _buildAnimatedItem(7, _sectionTitle('General')),

                      // Dark mode
                      _buildAnimatedItem(
                        8,
                        _toggleTile(
                          icon: Icons.dark_mode_rounded,
                          label: 'Modo oscuro',
                          value: settings.darkMode,
                          onChanged: (v) {
                            ref.read(settingsProvider.notifier).setDarkMode(v);
                          },
                        ),
                      ),

                      // Emergency contact
                      _buildAnimatedItem(
                        9,
                        GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          onTap: () =>
                              _showEmergencyDialog(settings.emergencyContact),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppTheme.alertRed.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.emergency_rounded,
                                  color: AppTheme.alertRed,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Contacto de emergencia',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(fontSize: 18),
                                    ),
                                    Text(
                                      settings.emergencyContact ??
                                          'Sin configurar',
                                      style: AppTheme.captionText.copyWith(
                                        color: isDarkMode
                                            ? null
                                            : AppTheme.textMutedLight,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppTheme.textMuted,
                                size: 26,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      Center(
                        child: Text(
                          'Kuidia v1.0.0',
                          style: AppTheme.captionText.copyWith(
                            color: AppTheme.textMuted.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmergencyDialog(String? currentContact) {
    _emergencyController.text = currentContact ?? '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Contacto de Emergencia',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        content: TextField(
          controller: _emergencyController,
          style: Theme.of(context).textTheme.bodyLarge,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            hintText: 'Ej: +52 55 1234 5678',
            prefixIcon: Icon(Icons.phone_rounded, color: AppTheme.accentOrange),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancelar',
              style: AppTheme.bodyMedium.copyWith(color: AppTheme.textMuted),
            ),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(settingsProvider.notifier)
                  .setEmergencyContact(_emergencyController.text.trim());
              Navigator.pop(ctx);
            },
            child: Text(
              'Guardar',
              style: AppTheme.bodyMedium.copyWith(color: AppTheme.accentOrange),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(title, style: Theme.of(context).textTheme.displaySmall),
    );
  }

  Widget _toggleTile({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.accentOrange, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontSize: 18),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppTheme.accentOrange.withValues(alpha: 0.5),
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppTheme.accentOrange;
              }
              return AppTheme.textMuted;
            }),
            inactiveTrackColor: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.cardLight
                : AppTheme.borderLight,
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedItem(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (index * 80)),
      curve: Curves.easeOut,
      builder: (context, value, ch) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: ch,
          ),
        );
      },
      child: child,
    );
  }
}
