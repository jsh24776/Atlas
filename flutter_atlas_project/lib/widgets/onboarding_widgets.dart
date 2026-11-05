import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Shared building blocks for the Atlas onboarding flow (Phase 3: animated).
///
/// Colors and text styles come from the active theme (AppTheme.light /
/// AppTheme.dark), so the screens follow the same black-and-white identity as
/// the Admin and Coach dashboards. All motion respects the device's
/// reduced-motion setting.

/// True when the user asked the OS to reduce motion.
bool onboardingReduceMotion(BuildContext context) =>
    MediaQuery.of(context).disableAnimations;

// ---------------------------------------------------------------------------
// Branding
// ---------------------------------------------------------------------------

/// Path of the official Atlas logo, once confirmed. Example:
///   const String kAtlasLogoAsset = 'assets/images/atlas_logo.png';
/// Remember to register the folder under `flutter: assets:` in pubspec.yaml.
/// While this is null, a drawn placeholder mark is shown instead.
const String kAtlasLogoAsset = 'assets/images/atlas_logo.png';

/// The Atlas logo. Every onboarding screen uses this one widget, so swapping
/// in the real logo is a one-line change (kAtlasLogoAsset above).
class AtlasLogo extends StatelessWidget {
  const AtlasLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: cs.onSurface,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Text(
        'A',
        style: TextStyle(
          color: cs.surface,
          fontSize: size * 0.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
          height: 1,
        ),
      ),
    );

    return Image.asset(
      kAtlasLogoAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

// ---------------------------------------------------------------------------
// Motion helpers
// ---------------------------------------------------------------------------

/// Fades and slides its child up once, the first time [active] becomes true.
/// Uses transforms only, so it never changes layout (no layout shift).
/// [order] staggers siblings: higher order starts a little later.
class StaggerIn extends StatefulWidget {
  const StaggerIn({
    super.key,
    required this.child,
    required this.active,
    this.order = 0,
    this.startScale = 1.0,
    this.offsetY = 18,
  });

  final Widget child;
  final bool active;
  final int order;
  final double startScale;
  final double offsetY;

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  bool _played = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (onboardingReduceMotion(context)) {
      _played = true;
      _c.value = 1;
    } else {
      _maybePlay();
    }
  }

  @override
  void didUpdateWidget(StaggerIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybePlay();
  }

  void _maybePlay() {
    if (_played || !widget.active) return;
    _played = true;
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final begin = math.min(widget.order * 0.06, 0.5);
    final curve = Interval(
      begin,
      math.min(begin + 0.45, 1.0),
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = curve.transform(_c.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.offsetY),
            child: Transform.scale(
              scale: widget.startScale + (1 - widget.startScale) * t,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Subtle press feedback (slight shrink) for buttons. Listens to raw pointer
/// events, so it never interferes with the button's own tap handling.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});

  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = onboardingReduceMotion(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !reduce ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Typography
// ---------------------------------------------------------------------------

/// Small uppercase, letter-spaced label (same style family as
/// "TODAY'S SCHEDULE" and "UP NEXT" on the Coach dashboard).
class OnboardingEyebrow extends StatelessWidget {
  const OnboardingEyebrow(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text.toUpperCase(),
      style: (theme.textTheme.labelSmall ?? const TextStyle()).copyWith(
        color: theme.colorScheme.onSurface.withAlpha(140),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
      ),
    );
  }
}

/// Large page headline.
class OnboardingHeadline extends StatelessWidget {
  const OnboardingHeadline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: (theme.textTheme.headlineMedium ?? const TextStyle()).copyWith(
        color: theme.colorScheme.onSurface,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -0.8,
      ),
    );
  }
}

/// Muted body copy.
class OnboardingBody extends StatelessWidget {
  const OnboardingBody(this.text, {super.key, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
        color: theme.colorScheme.onSurface.withAlpha(strong ? 220 : 150),
        fontSize: 15.5,
        height: 1.5,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress
// ---------------------------------------------------------------------------

/// Segmented progress indicator; each segment fills smoothly.
class OnboardingProgressBar extends StatelessWidget {
  const OnboardingProgressBar({
    super.key,
    required this.current,
    required this.total,
  });

  /// Zero-based index of the current step.
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = onboardingReduceMotion(context);
    return Semantics(
      label: 'Step ${current + 1} of $total',
      child: Row(
        children: List.generate(total, (i) {
          final reached = i <= current;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == total - 1 ? 0 : 5),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: Container(
                  height: 3,
                  alignment: Alignment.centerLeft,
                  color: cs.onSurface.withAlpha(36),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: reached ? 1.0 : 0.0),
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => FractionallySizedBox(
                      widthFactor: value,
                      child: Container(height: 3, color: cs.onSurface),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cards
// ---------------------------------------------------------------------------

/// Selectable card for the two optional survey questions.
/// Border width is constant, so selecting never shifts the layout.
class OnboardingOptionCard extends StatelessWidget {
  const OnboardingOptionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = onboardingReduceMotion(context);
    final fast = reduce ? Duration.zero : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AnimatedContainer(
          duration: fast,
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected
                ? cs.onSurface.withAlpha(22)
                : cs.onSurface.withAlpha(10),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? cs.onSurface : cs.onSurface.withAlpha(34),
              width: 1.4,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                child: Row(
                  children: [
                    Icon(icon, size: 21, color: cs.onSurface.withAlpha(200)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: cs.onSurface,
                          fontSize: 15,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: fast,
                      child: Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        key: ValueKey<bool>(selected),
                        size: 21,
                        color: selected
                            ? cs.onSurface
                            : cs.onSurface.withAlpha(70),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Feature card for the "What can you do with Atlas?" screen.
class OnboardingFeatureCard extends StatelessWidget {
  const OnboardingFeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.onSurface.withAlpha(10),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cs.onSurface.withAlpha(34)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: cs.onSurface.withAlpha(18),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 21, color: cs.onSurface),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: TextStyle(
                      color: cs.onSurface.withAlpha(150),
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Photo slot
// ---------------------------------------------------------------------------

/// Shows a local gym photo when [assetPath] exists in the app bundle, fading
/// it in; otherwise shows [fallback]. The slot has a fixed [height], so
/// neither state causes a layout shift. Photos are decoded at a capped width
/// to keep memory low.
///
/// Recommended asset: JPG or WebP, about 1600 px wide, under ~250 KB,
/// registered in pubspec.yaml under `flutter: assets:`.
class OnboardingPhoto extends StatefulWidget {
  const OnboardingPhoto({
    super.key,
    required this.assetPath,
    required this.fallback,
    this.height = 220,
  });

  final String assetPath;
  final Widget fallback;
  final double height;

  @override
  State<OnboardingPhoto> createState() => _OnboardingPhotoState();
}

class _OnboardingPhotoState extends State<OnboardingPhoto> {
  bool _exists = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      await rootBundle.load(widget.assetPath);
      if (mounted) setState(() => _exists = true);
    } catch (_) {
      // Asset not bundled: keep the fallback.
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = onboardingReduceMotion(context);
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedSwitcher(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 400),
        child: _exists
            ? ClipRRect(
                key: const ValueKey<String>('photo'),
                borderRadius: BorderRadius.circular(22),
                child: Image.asset(
                  widget.assetPath,
                  width: double.infinity,
                  height: widget.height,
                  fit: BoxFit.cover,
                  cacheWidth: 1200,
                  filterQuality: FilterQuality.high,
                ),
              )
            : Center(
                key: const ValueKey<String>('fallback'),
                child: widget.fallback,
              ),
      ),
    );
  }
}
