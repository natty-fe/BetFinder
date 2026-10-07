import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _splashBackground = Color(0xFF0D100B);
  static const _splashImage = 'assets/branding/logo.webp';

  late final AnimationController _controller;
  bool _didFinishSplash = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishSplash();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _finishSplash();
        return;
      }
      _controller.forward();
    });
  }

  void _finishSplash() {
    if (!mounted || _didFinishSplash) return;
    _didFinishSplash = true;
    context.go('/home');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _splashBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.18),
            radius: 1.15,
            colors: [
              Color(0xFF1A2615),
              Color(0xFF0D100B),
              Color(0xFF030503),
            ],
            stops: [0, 0.58, 1],
          ),
        ),
        child: SafeArea(
          child: SizedBox.expand(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final logoWidth =
                    math.min(width * (width < 600 ? 0.70 : 0.42), 420.0);
                final compact = height < 620;

                return Center(
                  child: Transform.translate(
                    offset: Offset(0, compact ? 6 : 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          _splashImage,
                          width: logoWidth,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                        const SizedBox(height: 14),
                        FadeTransition(
                          opacity: CurvedAnimation(
                            parent: _controller,
                            curve: const Interval(0.30, 1.0),
                          ),
                          child: Text(
                            'የኔ ቤት',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
