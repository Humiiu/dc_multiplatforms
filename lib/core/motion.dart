import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Sistem animasi terpusat Dian Catering.
/// Satu kurva easing, durasi cepat & terukur, tanpa overshoot/bounce.
class AppMotion {
  AppMotion._();

  static const Curve easeOut = Cubic(0.22, 1, 0.36, 1);

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 180);
  static const Duration page = Duration(milliseconds: 280);

  static const String profileAvatarHeroTag = 'profile-avatar';

  /// Transisi cross-fade halus antar tab BottomNavigationBar.
  static CustomTransitionPage<void> fadeTabPage({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: normal,
      reverseTransitionDuration: fast,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: easeOut);
        return FadeTransition(opacity: curved, child: child);
      },
    );
  }

  /// Transisi halus untuk halaman detail (Checkout, Edit Profile, Username, Password).
  /// Slide ringan (8% lebar) + fade agar transisi Hero avatar tetap mulus terlihat.
  static CustomTransitionPage<void> slideDetailPage({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: page,
      reverseTransitionDuration: const Duration(milliseconds: 240),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: easeOut,
          reverseCurve: Curves.easeInCubic,
        );
        final offset = Tween<Offset>(
          begin: const Offset(0.08, 0),
          end: Offset.zero,
        ).animate(curved);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(position: offset, child: child),
        );
      },
    );
  }

  /// Transisi halus untuk halaman Auth (fade + sedikit scale).
  static CustomTransitionPage<void> authPage({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: page,
      reverseTransitionDuration: normal,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: easeOut);
        final scale = Tween<double>(begin: 0.985, end: 1.0).animate(curved);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
    );
  }
}

/// Micro-interaction press-scale halus tanpa mengganggu GestureDetector / InkWell / scroll.
/// Juga menampilkan kursor klik & sedikit penekanan saat hover di Web/Desktop.
class AppPressScale extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double pressedScale;
  final double hoverScale;

  const AppPressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.98,
    this.hoverScale = 1.0,
  });

  @override
  State<AppPressScale> createState() => _AppPressScaleState();
}

class _AppPressScaleState extends State<AppPressScale> {
  bool _pressed = false;
  bool _hovered = false;
  Offset? _downPosition;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double targetScale;
    if (!widget.enabled) {
      targetScale = 1.0;
    } else if (_pressed) {
      targetScale = widget.pressedScale;
    } else if (_hovered) {
      targetScale = widget.hoverScale;
    } else {
      targetScale = 1.0;
    }

    return MouseRegion(
      cursor:
          widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered || _pressed) {
          setState(() {
            _hovered = false;
            _pressed = false;
          });
        }
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) {
          if (!widget.enabled) return;
          _downPosition = event.position;
          _setPressed(true);
        },
        onPointerMove: (event) {
          if (!_pressed || _downPosition == null) return;
          // Batalkan efek tekan jika user ternyata sedang scroll/drag
          if ((event.position - _downPosition!).distance > 10) {
            _setPressed(false);
          }
        },
        onPointerUp: (_) {
          _downPosition = null;
          _setPressed(false);
        },
        onPointerCancel: (_) {
          _downPosition = null;
          _setPressed(false);
        },
        child: AnimatedScale(
          scale: targetScale,
          duration: AppMotion.fast,
          curve: AppMotion.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
