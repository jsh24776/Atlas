import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/onboarding_widgets.dart';

/// Where the user wants to go when onboarding ends.
enum OnboardingDestination { login, register }

/// Everything collected during onboarding. Phase 4 will persist this locally;
/// [toMap] keeps the shape ready for a future backend.
class OnboardingResult {
  const OnboardingResult({
    required this.skipped,
    required this.destination,
    this.reason,
    this.source,
    this.sourceOther,
  });

  final bool skipped;
  final OnboardingDestination destination;
  final String? reason;
  final String? source;
  final String? sourceOther;

  Map<String, Object?> toMap() => {
        'skipped': skipped,
        'destination': destination.name,
        'reason': reason,
        'source': source,
        'sourceOther': sourceOther,
      };
}

/// Optional local gym photo for screen 2. If this file is not bundled, an
/// illustration is shown instead. Register it in pubspec.yaml to use it.
const String kWhyPhotoAsset = 'assets/images/onboarding/gym_interior.jpg';

/// Phase 3: onboarding UI with transitions and motion.
/// Persistence and Login/Register wiring (Phase 4) are not part of this file.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final ValueChanged<OnboardingResult> onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _pageCount = 7;
  static const Duration _pageDuration = Duration(milliseconds: 320);

  final PageController _controller = PageController();
  final TextEditingController _otherController = TextEditingController();

  int _index = 0;
  bool _busy = false; // blocks duplicate taps while a page change runs
  bool _finished = false; // blocks duplicate finish callbacks
  bool _leaving = false; // true while the screen fades out before closing

  String? _reason;
  String? _source;

  @override
  void dispose() {
    _controller.dispose();
    _otherController.dispose();
    super.dispose();
  }

  Future<void> _goTo(int page) async {
    if (_busy || _finished || page < 0 || page >= _pageCount) return;
    _busy = true;
    FocusScope.of(context).unfocus();
    try {
      if (onboardingReduceMotion(context)) {
        _controller.jumpToPage(page);
      } else {
        await _controller.animateToPage(
          page,
          duration: _pageDuration,
          curve: Curves.easeOutCubic,
        );
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _finish(
    OnboardingDestination destination, {
    bool skipped = false,
  }) async {
    if (_finished) return;
    _finished = true;
    final other = _otherController.text.trim();
    final result = OnboardingResult(
      skipped: skipped,
      destination: destination,
      reason: _reason,
      source: _source,
      sourceOther: _source == 'Other' && other.isNotEmpty ? other : null,
    );

    // Fade out first so the hand-off to the next screen is not abrupt.
    if (!mounted) return;
    final reduce = onboardingReduceMotion(context);
    setState(() => _leaving = true);
    if (!reduce) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }
    if (!mounted) return;
    widget.onFinished(result);
  }

  @override
  Widget build(BuildContext context) {
    final isFirst = _index == 0;
    final isLast = _index == _pageCount - 1;
    final reduce = onboardingReduceMotion(context);
    final fade = reduce ? Duration.zero : const Duration(milliseconds: 220);

    final pages = <Widget>[
      _WelcomePage(active: _index == 0),
      _WhyPage(active: _index == 1),
      _FeaturesPage(active: _index == 2),
      _DeveloperPage(active: _index == 3),
      _ReasonPage(
        active: _index == 4,
        selected: _reason,
        onSelect: (v) => setState(() => _reason = _reason == v ? null : v),
      ),
      _SourcePage(
        active: _index == 5,
        selected: _source,
        otherController: _otherController,
        onSelect: (v) => setState(() => _source = _source == v ? null : v),
      ),
      _TrialPage(active: _index == 6),
    ];

    return PopScope(
      // Android back button steps back through onboarding instead of exiting.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_index - 1);
      },
      child: AnimatedOpacity(
        opacity: _leaving ? 0 : 1,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // Fixed-height top area; it fades in/out instead of popping, and
                // nothing below it ever moves.
                SizedBox(
                  height: 56,
                  child: IgnorePointer(
                    ignoring: isFirst,
                    child: AnimatedOpacity(
                      opacity: isFirst ? 0 : 1,
                      duration: fade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => _goTo(_index - 1),
                              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                  size: 20),
                              tooltip: 'Back',
                            ),
                            Expanded(
                              child: OnboardingProgressBar(
                                current: _index,
                                total: _pageCount,
                              ),
                            ),
                            SizedBox(
                              width: 96,
                              child: IgnorePointer(
                                ignoring: isLast,
                                child: AnimatedOpacity(
                                  opacity: isLast ? 0 : 1,
                                  duration: fade,
                                  child: TextButton(
                                    onPressed: () => _finish(
                                      OnboardingDestination.login,
                                      skipped: true,
                                    ),
                                    child: const Text('Skip'),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _pageCount,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => _PageTransition(
                      controller: _controller,
                      index: i,
                      child: pages[i],
                    ),
                  ),
                ),
                _BottomBar(
                  isFirst: isFirst,
                  isLast: isLast,
                  onNext: () => _goTo(_index + 1),
                  onSkipIntro: () =>
                      _finish(OnboardingDestination.login, skipped: true),
                  onRegister: () => _finish(OnboardingDestination.register),
                  onLogin: () => _finish(OnboardingDestination.login),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page transition: pages fade as they slide (the slide itself comes from the
// PageView). Skipped entirely when reduced motion is on.
// ---------------------------------------------------------------------------

class _PageTransition extends StatelessWidget {
  const _PageTransition({
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (onboardingReduceMotion(context)) return child;
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        double page = index.toDouble();
        if (controller.hasClients && controller.position.haveDimensions) {
          page = controller.page ?? page;
        }
        final delta = (page - index).abs().clamp(0.0, 1.0).toDouble();
        return Opacity(opacity: 1 - delta * 0.7, child: child);
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom action area
// ---------------------------------------------------------------------------

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.isFirst,
    required this.isLast,
    required this.onNext,
    required this.onSkipIntro,
    required this.onRegister,
    required this.onLogin,
  });

  final bool isFirst;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onSkipIntro;
  final VoidCallback onRegister;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final reduce = onboardingReduceMotion(context);
    final swap = reduce ? Duration.zero : const Duration(milliseconds: 200);

    final big = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
      textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
    );

    final String primaryLabel;
    final VoidCallback primaryAction;
    if (isFirst) {
      primaryLabel = 'Get Started';
      primaryAction = onNext;
    } else if (isLast) {
      primaryLabel = 'Create Your Gym Account';
      primaryAction = onRegister;
    } else {
      primaryLabel = 'Continue';
      primaryAction = onNext;
    }

    final Widget secondary;
    if (isFirst) {
      secondary = TextButton(
        key: const ValueKey<String>('skip'),
        onPressed: onSkipIntro,
        child: const Text('Skip Introduction'),
      );
    } else if (isLast) {
      secondary = TextButton(
        key: const ValueKey<String>('login'),
        onPressed: onLogin,
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Already Have an Account? Log In', maxLines: 1),
        ),
      );
    } else {
      secondary = const SizedBox.shrink(key: ValueKey<String>('none'));
    }

    // Fixed height so the page area never changes size between screens.
    return SizedBox(
      height: 128,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Entrance: the main button rises into place once on first launch.
            StaggerIn(
              active: true,
              order: 6,
              offsetY: 14,
              child: PressScale(
                child: FilledButton(
                  style: big,
                  onPressed: primaryAction,
                  child: AnimatedSwitcher(
                    duration: swap,
                    child: FittedBox(
                      key: ValueKey<String>(primaryLabel),
                      fit: BoxFit.scaleDown,
                      child: Text(primaryLabel, maxLines: 1),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 44,
              child: AnimatedSwitcher(duration: swap, child: secondary),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page frame: scrolls on small screens, fills the height on large ones.
// This avoids overflow by fixing the layout constraint rather than
// shrinking fonts.
// ---------------------------------------------------------------------------

class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.children, this.center = false});

  final List<Widget> children;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = math.max(0.0, constraints.maxHeight - 24);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Column(
              mainAxisAlignment:
                  center ? MainAxisAlignment.center : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        );
      },
    );
  }
}

/// Wraps a page element in the staggered entrance.
Widget _reveal(bool active, int order, Widget child,
    {double startScale = 1.0}) {
  return StaggerIn(
    active: active,
    order: order,
    startScale: startScale,
    child: child,
  );
}

// ---------------------------------------------------------------------------
// Screen 1 – Welcome
// ---------------------------------------------------------------------------

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Stack(
      children: [
        // Soft, static spotlight behind the logo (no continuous animation).
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.45),
                  radius: 0.95,
                  colors: [
                    cs.onSurface.withAlpha(22),
                    cs.onSurface.withAlpha(0),
                  ],
                ),
              ),
            ),
          ),
        ),
        _PageFrame(
          center: true,
          children: [
            _reveal(active, 0, const AtlasLogo(size: 96), startScale: 0.86),
            const SizedBox(height: 36),
            _reveal(active, 1, const OnboardingEyebrow('Welcome to Atlas')),
            const SizedBox(height: 12),
            _reveal(
              active,
              2,
              Text(
                'Meet Atlas.',
                style: TextStyle(
                  color: cs.onSurface,
                  fontSize: 46,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                  letterSpacing: -1.6,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _reveal(
              active,
              3,
              Text(
                'Your gym. Your people. One platform.',
                style: TextStyle(
                  color: cs.onSurface.withAlpha(220),
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _reveal(
              active,
              4,
              const OnboardingBody(
                'A smarter and more organized way to manage your gym '
                'operations, coaches, clients, and fitness programs.',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 2 – Why Atlas was created
// ---------------------------------------------------------------------------

class _WhyPage extends StatelessWidget {
  const _WhyPage({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return _PageFrame(
      children: [
        _reveal(active, 0, const OnboardingEyebrow('Why Atlas')),
        const SizedBox(height: 12),
        _reveal(
          active,
          1,
          const OnboardingHeadline('Built to make gym management simpler.'),
        ),
        const SizedBox(height: 20),
        _reveal(
          active,
          2,
          const OnboardingPhoto(
            assetPath: kWhyPhotoAsset,
            height: 220,
            fallback: _OrganizedIllustration(),
          ),
        ),
        const SizedBox(height: 22),
        _reveal(
          active,
          3,
          const OnboardingBody(
            'Managing a gym involves more than training people. It requires '
            'organizing clients, managing coaches, scheduling sessions, '
            'tracking progress, and handling everyday operations.',
          ),
        ),
        const SizedBox(height: 12),
        _reveal(
          active,
          4,
          const OnboardingBody(
            'Atlas was created to bring these important tasks together in one '
            'organized platform.',
            strong: true,
          ),
        ),
      ],
    );
  }
}

/// Theme-based illustration of "organized operations": a mini schedule card
/// in the same style as the Coach dashboard rows. Shown whenever the optional
/// gym photo is not bundled.
class _OrganizedIllustration extends StatelessWidget {
  const _OrganizedIllustration();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget row(String initials, double w1, double w2, bool done) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.onSurface.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Text(
                initials,
                style: TextStyle(
                  color: cs.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: w1,
                    child: Container(
                      height: 9,
                      decoration: BoxDecoration(
                        color: cs.onSurface.withAlpha(120),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  FractionallySizedBox(
                    widthFactor: w2,
                    child: Container(
                      height: 7,
                      decoration: BoxDecoration(
                        color: cs.onSurface.withAlpha(44),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              done ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: done ? cs.onSurface : cs.onSurface.withAlpha(70),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: cs.onSurface.withAlpha(10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.onSurface.withAlpha(34)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row('MA', 0.62, 0.42, true),
          Divider(height: 1, color: cs.onSurface.withAlpha(26)),
          row('EL', 0.54, 0.5, true),
          Divider(height: 1, color: cs.onSurface.withAlpha(26)),
          row('DA', 0.7, 0.36, false),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 3 – What can you do with Atlas?
// ---------------------------------------------------------------------------

class _FeaturesPage extends StatelessWidget {
  const _FeaturesPage({required this.active});

  final bool active;

  static const List<(IconData, String, String)> _features = [
    (
      Icons.groups_outlined,
      'Client Management',
      'Organize and manage your gym clients.',
    ),
    (
      Icons.badge_outlined,
      'Coach Management',
      'Manage coaches and their assigned clients.',
    ),
    (
      Icons.calendar_month_outlined,
      'Scheduling',
      'Organize training appointments and schedules.',
    ),
    (
      Icons.fitness_center,
      'Workout Programs',
      'Create and manage workout programs.',
    ),
    (
      Icons.task_alt_outlined,
      'Session Tracking',
      'Track completed sessions and remaining sessions.',
    ),
    (
      Icons.payments_outlined,
      'Payments and Reports',
      'Monitor payments, earnings, and gym operations.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _PageFrame(
      children: [
        _reveal(active, 0, const OnboardingEyebrow('What you can do')),
        const SizedBox(height: 12),
        _reveal(
          active,
          1,
          const OnboardingHeadline(
            'Everything your gym needs, organized in one place.',
          ),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < _features.length; i++)
          _reveal(
            active,
            2 + i,
            OnboardingFeatureCard(
              icon: _features[i].$1,
              title: _features[i].$2,
              description: _features[i].$3,
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 4 – Meet the developer
// ---------------------------------------------------------------------------

class _DeveloperPage extends StatelessWidget {
  const _DeveloperPage({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _PageFrame(
      children: [
        _reveal(active, 0, const AtlasLogo(size: 34)),
        const SizedBox(height: 24),
        _reveal(active, 1, const OnboardingEyebrow('Meet the developer')),
        const SizedBox(height: 12),
        _reveal(active, 2, const OnboardingHeadline('Created with a vision.')),
        const SizedBox(height: 28),
        _reveal(
          active,
          3,
          Text(
            'Gabriel Joshua Regidor',
            style: TextStyle(
              color: cs.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(height: 4),
        _reveal(
          active,
          4,
          Text(
            'Developer and Creator of Atlas',
            style: TextStyle(
              color: cs.onSurface.withAlpha(140),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 22),
        _reveal(
          active,
          5,
          const OnboardingBody(
            'Atlas was developed with the goal of making gym management '
            'simpler, more organized, and more accessible.',
          ),
        ),
        const SizedBox(height: 12),
        _reveal(
          active,
          6,
          const OnboardingBody(
            'The idea behind Atlas is to bring gym owners, coaches, and '
            'clients together through one platform while making everyday gym '
            'operations easier to manage.',
          ),
        ),
        const SizedBox(height: 24),
        _reveal(
          active,
          7,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: cs.onSurface, width: 2),
              ),
            ),
            child: Text(
              '“Atlas represents my vision of combining technology and '
              'fitness to create something practical, useful, and '
              'meaningful.”',
              style: TextStyle(
                color: cs.onSurface.withAlpha(230),
                fontSize: 16,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 5 – What brought you to Atlas? (optional)
// ---------------------------------------------------------------------------

class _ReasonPage extends StatelessWidget {
  const _ReasonPage({
    required this.active,
    required this.selected,
    required this.onSelect,
  });

  final bool active;
  final String? selected;
  final ValueChanged<String> onSelect;

  static const List<(IconData, String)> _options = [
    (Icons.storefront_outlined, 'I own or manage a gym.'),
    (Icons.fitness_center, "I'm a fitness coach or personal trainer."),
    (Icons.explore_outlined, "I'm interested in exploring Atlas."),
    (Icons.thumb_up_alt_outlined, 'Someone recommended Atlas to me.'),
    (Icons.more_horiz, 'Other'),
  ];

  @override
  Widget build(BuildContext context) {
    return _PageFrame(
      children: [
        _reveal(active, 0, const OnboardingEyebrow('Optional')),
        const SizedBox(height: 12),
        _reveal(active, 1, const OnboardingHeadline("Let's get to know you.")),
        const SizedBox(height: 14),
        _reveal(
          active,
          2,
          const OnboardingBody(
              'What made you interested in downloading Atlas?'),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < _options.length; i++)
          _reveal(
            active,
            3 + i,
            OnboardingOptionCard(
              icon: _options[i].$1,
              label: _options[i].$2,
              selected: selected == _options[i].$2,
              onTap: () => onSelect(_options[i].$2),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 6 – Where did you hear about Atlas? (optional)
// ---------------------------------------------------------------------------

class _SourcePage extends StatelessWidget {
  const _SourcePage({
    required this.active,
    required this.selected,
    required this.otherController,
    required this.onSelect,
  });

  final bool active;
  final String? selected;
  final TextEditingController otherController;
  final ValueChanged<String> onSelect;

  static const List<(IconData, String)> _options = [
    (Icons.public, 'Facebook'),
    (Icons.photo_camera_outlined, 'Instagram'),
    (Icons.music_note_outlined, 'TikTok'),
    (Icons.play_circle_outline, 'YouTube'),
    (Icons.people_outline, 'Friends or colleagues'),
    (Icons.school_outlined, 'School or university'),
    (Icons.more_horiz, 'Other'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _PageFrame(
      children: [
        _reveal(active, 0, const OnboardingEyebrow('Optional')),
        const SizedBox(height: 12),
        _reveal(
          active,
          1,
          const OnboardingHeadline('Where did you discover Atlas?'),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < _options.length; i++)
          _reveal(
            active,
            2 + i,
            OnboardingOptionCard(
              icon: _options[i].$1,
              label: _options[i].$2,
              selected: selected == _options[i].$2,
              onTap: () => onSelect(_options[i].$2),
            ),
          ),
        if (selected == 'Other')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextField(
              controller: otherController,
              autofocus: true,
              maxLength: 60,
              textInputAction: TextInputAction.done,
              style: TextStyle(color: cs.onSurface, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Tell us where (optional)',
                counterText: '',
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: cs.onSurface.withAlpha(34)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: cs.onSurface.withAlpha(34)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: cs.onSurface, width: 1.4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 7 – Your journey starts here
// ---------------------------------------------------------------------------

class _TrialPage extends StatelessWidget {
  const _TrialPage({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _PageFrame(
      center: true,
      children: [
        _reveal(active, 0, const AtlasLogo(size: 44), startScale: 0.9),
        const SizedBox(height: 28),
        _reveal(active, 1, const OnboardingEyebrow('Get started')),
        const SizedBox(height: 12),
        _reveal(
          active,
          2,
          const OnboardingHeadline('Your gym journey starts here.'),
        ),
        const SizedBox(height: 14),
        _reveal(
          active,
          3,
          const OnboardingBody(
            'Everything you need to manage your gym, coaches, clients, and '
            'daily operations starts with Atlas.',
          ),
        ),
        const SizedBox(height: 24),
        _reveal(
          active,
          4,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: cs.onSurface.withAlpha(10),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: cs.onSurface.withAlpha(60)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '7 DAYS FREE',
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Explore Atlas with full access to the Admin and Coach '
                  'dashboards during the free trial.',
                  style: TextStyle(
                    color: cs.onSurface.withAlpha(170),
                    fontSize: 14.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'No payment required to start.',
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
