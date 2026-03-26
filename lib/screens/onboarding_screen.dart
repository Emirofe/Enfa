import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../providers/providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onFinished;

  const OnboardingScreen({super.key, required this.onFinished});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  double _previewFontScale = 1.0;

  late AnimationController _iconController;
  late Animation<double> _iconBounce;

  final List<_OnboardingSlide> _slides = const [
    _OnboardingSlide(
      assetImage: 'assets/images/logo.png',
      gradientColors: [Color(0xFFFF6B35), Color(0xFFFF8F66)],
      title: '¡Bienvenido a Kuidia!',
      description:
          'Tu compañero para nunca olvidar tus medicamentos.\n\nKuidia te recuerda cuándo tomar cada pastilla, de forma fácil y sencilla.',
    ),
    _OnboardingSlide(
      icon: Icons.camera_alt_rounded,
      gradientColors: [Color(0xFFFF6B35), Color(0xFFFF8F66)],
      title: 'Agrega tus medicamentos',
      description:
          'Solo toma una foto de tu receta médica y Kuidia lee los medicamentos automáticamente.\n\nTambién puedes agregarlos a mano si lo prefieres.',
    ),
    _OnboardingSlide(
      icon: Icons.notifications_active_rounded,
      gradientColors: [Color(0xFFFF6B35), Color(0xFFFF8F66)],
      title: 'Te recordamos a tiempo',
      description:
          'Recibirás una alerta cuando sea hora de tu medicamento.\n\nAsí no se te olvida ninguno. ¡Tu salud es lo primero!',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _iconController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _iconBounce = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _iconController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _iconController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _finish() {
    // Guardar fontSize elegido y marcar onboarding como completado
    ref.read(settingsProvider.notifier).setFontSize(_previewFontScale);
    ref.read(settingsProvider.notifier).setOnboardingCompleted(true);
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    // Forzamos un tema claro para el onboarding
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(color: AppTheme.backgroundLight),
          child: SafeArea(
            child: Column(
              children: [
                // Skip button
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextButton(
                      onPressed: _finish,
                      child: Text(
                        'Omitir',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textMutedLight,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),

                // PageView
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: 5, // 3 intro + 1 font + 1 scan start
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemBuilder: (context, index) {
                      if (index < 3) return _buildSlide(_slides[index]);
                      if (index == 3) return _buildFontSizeSlide();
                      if (index == 4) return _buildFinalSlide();
                      return const SizedBox();
                    },
                  ),
                ),

                // Dots indicator
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final isActive = _currentPage == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        width: isActive ? 28 : 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppTheme.accentOrange
                              : AppTheme.textMutedLight.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      );
                    }),
                  ),
                ),

                // Button
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                  child: GestureDetector(
                    onTap: _currentPage == 4 ? _finish : _nextPage,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: double.infinity,
                      height: 68,
                      decoration: BoxDecoration(
                        gradient: AppTheme.orangeGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentOrange.withValues(alpha: 0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _currentPage == 4
                              ? '¡Escanear mi primera receta!'
                              : (_currentPage == 3
                                  ? '¡Perfecto, continuar!'
                                  : 'Siguiente'),
                          style: AppTheme.buttonText.copyWith(fontSize: 18),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(_OnboardingSlide slide) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated icon
          AnimatedBuilder(
            animation: _iconBounce,
            builder: (context, child) {
              return Transform.scale(
                scale: _iconBounce.value,
                child: child,
              );
            },
            child: Container(
              width: 130,
              height: 130,
              decoration: slide.assetImage != null
                  ? null
                  : BoxDecoration(
                      gradient: LinearGradient(
                        colors: slide.gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(38),
                      boxShadow: [
                        BoxShadow(
                          color: slide.gradientColors[0].withValues(alpha: 0.4),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
              child: slide.assetImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(38),
                      child: Image.asset(
                        slide.assetImage!,
                        width: 130,
                        height: 130,
                        fit: BoxFit.cover,
                      ),
                    )
                  : Icon(slide.icon, color: Colors.white, size: 65),
            ),
          ),

          const SizedBox(height: 50),

          Text(
            slide.title,
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 28,
                  color: AppTheme.textMainLight,
                ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          Text(
            slide.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textMutedLight,
                  fontSize: 17,
                  height: 1.6,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFontSizeSlide() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B35), Color(0xFFFF8F66)],
              ),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF6B35).withValues(alpha: 0.4),
                  blurRadius: 25,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.text_fields_rounded,
              color: Colors.white,
              size: 55,
            ),
          ),

          const SizedBox(height: 40),

          Text(
            '¿Cómo ves este texto?',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 26,
                  color: AppTheme.textMainLight,
                ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          Text(
            'Ajusta el tamaño hasta que se vea cómodo para ti.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textMutedLight,
                  fontSize: 16,
                  height: 1.5,
                ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 30),

          // Preview card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softShadow,
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: Column(
              children: [
                Text(
                  'Paracetamol 500mg',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontSize: 18 * (0.85 + (_previewFontScale * 0.3)),
                        color: AppTheme.textMainLight,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  '1 tableta · Cada 8 horas',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textMutedLight,
                        fontSize: 14 * (0.85 + (_previewFontScale * 0.3)),
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '8:00 AM',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.accentOrange,
                        fontWeight: FontWeight.w600,
                        fontSize: 16 * (0.85 + (_previewFontScale * 0.3)),
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Slider
          Row(
            children: [
              Text(
                'A',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textMutedLight,
                      fontSize: 14,
                    ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: AppTheme.accentOrange,
                    inactiveTrackColor: AppTheme.borderLight,
                    thumbColor: AppTheme.accentOrange,
                    overlayColor: AppTheme.accentOrange.withValues(alpha: 0.2),
                    trackHeight: 8,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 16),
                  ),
                  child: Slider(
                    value: _previewFontScale,
                    onChanged: (v) => setState(() => _previewFontScale = v),
                  ),
                ),
              ),
              Text(
                'A',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      fontSize: 28,
                      color: AppTheme.textMainLight,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinalSlide() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          AnimatedBuilder(
            animation: _iconBounce,
            builder: (context, child) {
              return Transform.scale(
                scale: _iconBounce.value,
                child: child,
              );
            },
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.accentOrange, Color(0xFFFF8F66)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(38),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentOrange.withValues(alpha: 0.4),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.document_scanner_rounded,
                color: Colors.white,
                size: 65,
              ),
            ),
          ),

          const SizedBox(height: 50),

          Text(
            '¡Todo listo!',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 28,
                  color: AppTheme.textMainLight,
                ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          Text(
            'Para empezar, vamos a tomar una foto de tu primera receta médica.\n\nPrepara la cámara.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textMutedLight,
                  fontSize: 17,
                  height: 1.6,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _OnboardingSlide {
  final IconData? icon;
  final String? assetImage;
  final List<Color> gradientColors;
  final String title;
  final String description;

  const _OnboardingSlide({
    this.icon,
    this.assetImage,
    required this.gradientColors,
    required this.title,
    required this.description,
  });
}
