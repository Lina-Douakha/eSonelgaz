import 'package:flutter/material.dart';
import 'screens/authenticate/language_selection_screen.dart'; // adapte le chemin si besoin

/// ============================================================================
/// SPLASH SCREEN — SONELGAZTECH (reveal séquentiel, une image à la fois)
/// ============================================================================
///
/// Toutes les images ont le même canevas (même dimensions) et sont
/// transparentes (pas de fond). Chaque image apparaît l'une après l'autre
/// (fade + léger "pop") et reste ensuite affichée en permanence : rien ne
/// disparaît. Quand la dernière image de la liste apparaît, toutes les
/// précédentes sont toujours visibles en dessous => le logo est complet.
///
/// Une fois l'animation terminée, l'écran reste figé (pas de navigation
/// automatique) — décommente `_goToNextScreen` si tu veux enchaîner.
/// ============================================================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  static const double _logoSize = 520;
  static const String _assetsPath = 'assets/images/';

  // ---------------------------------------------------------------------
  // ORDRE D'APPARITION DES IMAGES.
  // Change simplement cette liste si l'ordre logique de ton logo est
  // différent (ex: ['6.png', '5.png', '4.png', '3.png', '2.png', '1.png']).
  // ---------------------------------------------------------------------
  static const List<String> _assetOrder = [
    '1.png',
    '2.png',
    '3.png',
    '4.png',
    '5.png',
    '6.png',
  ];

  late final AnimationController _controller;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;

  // Fraction de la timeline principale réservée au reveal séquentiel
  // (le reste, avant 1.0, laisse un petit temps de respiration à la fin).
  static const double _revealEnd = 0.92;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500 * _assetOrder.length + 600),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.03).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.03, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_pulseController);

    _controller.forward().whenComplete(() {
      _pulseController.forward().whenComplete(_goToNextScreen);
    });
  }

  void _goToNextScreen() {
    if (!mounted) return;
    // TODO: remplacer par la route réelle une fois validé, ex:
    // Navigator.of(context).pushReplacement(
    //   MaterialPageRoute(builder: (_) => const AuthWrapper()),
    // );
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// Intervalle non-chevauchant (avec un léger recouvrement pour la fluidité)
  /// pour l'image d'index [i] sur le nombre total [count] d'images.
  Animation<double> _revealFor(int i, int count) {
    final step = _revealEnd / count;
    final overlap = step * 0.35; // 35% de chevauchement pour un effet fluide
    final start = (i * step - overlap).clamp(0.0, 1.0);
    final end = ((i + 1) * step).clamp(0.0, 1.0);
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOutBack),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBlueBg,
      body: Stack(
        children: [
          Center(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) => Transform.scale(scale: _pulseScale.value, child: child),
              child: SizedBox(
                width: _logoSize,
                height: _logoSize,
                child: _buildLogoStack(),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
                  );
                },
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFF003DA5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_forward, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoStack() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: List.generate(_assetOrder.length, (i) {
            final reveal = _revealFor(i, _assetOrder.length);
            final opacity = reveal.value.clamp(0.0, 1.0);
            // léger "pop" : part d'un peu plus petit et légèrement décalé vers le bas
            final scale = 0.85 + 0.15 * opacity;
            final dy = 12 * (1 - opacity);

            return Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Transform.scale(
                  scale: scale,
                  child: Image.asset(
                    '$_assetsPath${_assetOrder[i]}',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}