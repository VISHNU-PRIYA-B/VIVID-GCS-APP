import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vivid_mapping_sandbox/modules/wiper-gcs/screens/tasks_screen.dart';
import 'package:vivid_mapping_sandbox/shared/login.dart';
import 'package:vivid_mapping_sandbox/shared/settings_screen.dart';
import 'package:vivid_mapping_sandbox/ui/app_theme.dart';
import 'package:vivid_mapping_sandbox/ui/gcs_sidebar.dart';
import 'package:vivid_mapping_sandbox/ui/gcs_widgets.dart';

class BotSelectScreen extends StatefulWidget {
  const BotSelectScreen({super.key});

  @override
  State<BotSelectScreen> createState() => _BotSelectScreenState();
}

class _BotSelectScreenState extends State<BotSelectScreen>
    with TickerProviderStateMixin {
  late final AnimationController _stagger;
  late final List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _stagger = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _anims = List.generate(
      3,
      (i) => CurvedAnimation(
        parent: _stagger,
        curve: Interval(i * 0.15, 0.65 + i * 0.12, curve: Curves.easeOutCubic),
      ),
    );
    _stagger.forward();
  }

  @override
  void dispose() {
    _stagger.dispose();
    super.dispose();
  }

  void _confirmSignOut(BuildContext ctx) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          backgroundColor: AppTheme.bgPanel,
          title: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.red.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.red.withOpacity(0.35)),
                ),
                child: Icon(
                  Icons.logout_rounded,
                  size: 16,
                  color: AppTheme.red,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Sign Out',
                style: AppTheme.display(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textHi,
                ),
              ),
            ],
          ),
          content: Text(
            'End your session and return\nto the login screen?',
            style: AppTheme.body(
              fontSize: 12,
              color: AppTheme.textMid,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(
                'CANCEL',
                style: AppTheme.body(
                  fontSize: 11,
                  color: AppTheme.textMid,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: Text(
                'SIGN OUT',
                style: AppTheme.body(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.red,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  List<SidebarItem> _sidebarItems(BuildContext ctx) => [
    SidebarItem(
      icon: Icons.settings_outlined,
      label: 'System Settings',
      sublabel: 'Configuration',
      onTap: () => Navigator.push(
        ctx,
        MaterialPageRoute(builder: (_) => const SettingsScreen()),
      ),
    ),
  ];
   List<SidebarItem> _bottomItems(BuildContext ctx) => [
    SidebarItem(
      
      icon: Icons.logout_rounded,
      
      label: 'Sign Out',
      sublabel: 'End session',
      accent: AppTheme.red,
      onTap: () => _confirmSignOut(ctx),
    ),
   ];
  

  @override
  Widget build(BuildContext context) {
    // 👉 THE FIX: Wraps the entire screen to instantly update when theme changes in the background
    return ValueListenableBuilder<bool>(
      valueListenable: AppTheme.isLightMode,
      builder: (context, isLight, child) {
        final size = MediaQuery.of(context).size;
        final pad = AppTheme.screenPad(context);
        final isWide = size.width >= 600;

        return GcsScaffold(
          screenTitle: 'Control Module',
          screenCode: 'SYS · BOT · SELECT',
          items: _sidebarItems(context),
          bottomItems: _bottomItems(context),
          activeIndex: -1,
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: GridPainter(
                    spacing: 32,
                    color: AppTheme.borderDim.withOpacity(0.4),
                  ),
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: pad, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FadeSlide(
                        anim: _anims[0],
                        child:Padding(padding: const EdgeInsets.only(left: 30.0),
                        // padding: const EdgeInsets.only(left: 4.0)
                        
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SELECT MODULE',
                              style: AppTheme.body(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.amber,
                                letterSpacing: 1.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Robotic Control\nInterfaces',
                              style: AppTheme.display(
                                fontSize: AppTheme.adaptive(context, 28, 34),
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textHi,
                                height: 1.1,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                PulseDot(color: AppTheme.green, size: 6),
                                const SizedBox(width: 6),
                                Text(
                                  '2 MODULES AVAILABLE',
                                  style: AppTheme.body(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMid,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(width: 24),
                                GcsChip(label: 'ONLINE', color: AppTheme.green),
                              ],
                            ),
                          ],
                        ),
                      ),
                      ),
                      const SizedBox(height: 28),

                      if (isWide)
                        _FadeSlide(
                          anim: _anims[1],
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _BotCard(
                                  // t1,t2
                                  title: 'WIPERQUE',
                                  code: 'Wiperque-GCS',
                                  subtitle: 'High-Rise Facade Cleaning Robot',
                                  description:
                                      'Task-based facade cleaning operations. '
                                      'Multi-camera vision streams. '
                                      'Real-time altitude & cleaning telemetry.',
                                  icon: Icons.water_drop_rounded,
                                  accent: AppTheme.cyan,
                                  glow: AppTheme.cyanGlow,
                                  tag: 'USB - UART',
                                  tagColor: AppTheme.cyan,
                                  specs: const ['RTSP', 'Telemetry', 'Mapping'],
                                  status: 'READY',
                                  statusColor: AppTheme.green,
                                  onTap: () {},
                                  onLaunch: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const TasksScreen(),
                                      ),
                                    );
                                  },
                                 
                                  // onTap: () => Navigator.push(
                                  //   context,
                                  //   MaterialPageRoute(
                                  //     builder: (_) => const TasksScreen(),
                                  //   ),
                                  // ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _BotCard(
                                  // t1,t2
                                  title: 'VIBRANTQUE',
                                  code: 'Vibrantque-GCS',
                                  subtitle: 'Industrial Spray Painting Robot',
                                  description:
                                      'MAVLink v2 telemetry over USB serial. '
                                      'RTSP/WebRTC camera feeds. '
                                      'Rail system & cobot joint control.',
                                  icon: Icons.format_paint_rounded,
                                  accent: AppTheme.orange,
                                  glow: AppTheme.orangeGlow,
                                  tag: 'USB - UART',
                                  tagColor: AppTheme.orange,
                                  specs: const [
                                    'Telemetry',
                                    'RTSP',
                                  ],
                                  status: 'PAUSED',
                                  statusColor: AppTheme.amber,
                                  onTap: () {},
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          children: [
                            _FadeSlide(
                              anim: _anims[2],
                              child: _BotCard(
                                // t1,t2
                                title: 'Wiperque BOT',
                                code: 'WIPERQUE-GCS',
                                subtitle: 'High-Rise Wiperque Robot',
                                description:
                                    'Task management · Cameras · Telemetry',
                                icon: Icons.water_drop_rounded,
                                accent: AppTheme.cyan,
                                glow: AppTheme.cyanGlow,
                                tag: 'USB / UART',
                                tagColor: AppTheme.cyan,
                                specs: const ['RTSP', 'Telemetry', 'Mapping'],
                                status: 'READY',
                                statusColor: AppTheme.green,
                                onTap: () {},
                                  onLaunch: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const TasksScreen(),
                                      ),
                                    );
                                  },
                                // onTap: () => Navigator.push(
                                //   context,
                                //   MaterialPageRoute(
                                //     builder: (_) => const TasksScreen(),
                                //   ),
                                // ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _FadeSlide(
                              anim: _anims[1],
                              child: _BotCard(
                                // t1,t2
                                title: 'Vibrantque Bot',
                                code: 'VIBRANTQUE-GCS',
                                subtitle: 'Industrial Spray Painting Robot',
                                description:
                                    'MAVLink v2 · USB serial · RTSP/WebRTC',
                                icon: Icons.format_paint_rounded,
                                accent: AppTheme.orange,
                                glow: AppTheme.orangeGlow,
                                tag: 'USB - UART',
                                tagColor: AppTheme.orange,
                                specs: const ['RTSP', 'Telemetry'],
                                status: 'PAUSED',
                                statusColor: AppTheme.amber,
                                onTap: () {},
                              ),
                            ),
                          ],
                        ),

                      const SizedBox(height: 28),
                      _FadeSlide(
                        anim: _anims[2],
                        child: Center(
                          child: Text(
                            'VIVIDOBOTS  ·  GCS v2.0  ·  ADAPTIVE BUILD',
                            style: AppTheme.body(
                              fontSize: 8,
                              color: AppTheme.textLo,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Bot card ──────────────────────────────────────────────────────────────────
class _BotCard extends StatefulWidget {
  // final String title;
  // t1,t2
  final String title;
  // final String title2;
  final String code;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color accent;
  final Color glow;
  final String tag;
  final Color tagColor;
  final List<String> specs;
  final String status;
  final Color statusColor;
  final VoidCallback onTap;
  final Future<void> Function()? onLaunch; // null = swipe disabled

  const _BotCard({
    // required this.title,
    // t1,t2
    required this.title,
    // required this.title2,
    required this.code,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.accent,
    required this.glow,
    required this.tag,
    required this.tagColor,
    required this.specs,
    required this.status,
    required this.statusColor,
    required this.onTap,
    this.onLaunch,
  });

  @override
  State<_BotCard> createState() => _BotCardState();
}

class _BotCardState extends State<_BotCard> {
  // bool _pressed = false;
  // bool _launching = false;

  bool _pressed = false;
  bool _launching = false;
  bool _dragging = false;
  double _dragX = 0;

  Future<void> _launch() async {
    if (_launching || widget.onLaunch == null) return;
    _launching = true;
    await widget.onLaunch!();
    if (!mounted) return;
    setState(() {
      _launching = false;
      _dragging = false;
      _dragX = 0; // animates back to the start on return
    });
  }

  Widget _buildLaunchPill(Color accent, bool light) {
    final bool enabled = widget.onLaunch != null;
    const double boxW = 52;

    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: Container(
        height: 52,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: AppTheme.bgRaised.withOpacity(light ? 0.6 : 0.4),
          borderRadius: BorderRadius.circular(AppTheme.rLg),
          border: Border.all(color: AppTheme.borderMid),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double maxDrag = constraints.maxWidth - boxW;
            final double progress =
                maxDrag > 0 ? (_dragX / maxDrag).clamp(0.0, 1.0) : 0.0;

            return Stack(
              children: [
                // Label stays still and fades as the box passes over it
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: boxW),
                    child: Center(
                      child: Opacity(
                        opacity: 1.0 - progress,
                        child: Text(
                          'Launch ${widget.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textHi,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Draggable icon box
                AnimatedPositioned(
                  duration: _dragging
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  left: _dragX,
                  top: 0,
                  bottom: 0,
                  width: boxW,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    // onHorizontalDragStart: enabled && !_launching
                    //     ? (_) => setState(() => _dragging = true)
                    //     : null,
                    onHorizontalDragStart: enabled && !_launching
                      ? (_) => setState(() {
                            _dragging = true;
                            _pressed = false;
                          })
                      : null,
                    onHorizontalDragUpdate: enabled && !_launching
                        ? (d) {
                            final double next =
                                (_dragX + d.delta.dx).clamp(0.0, maxDrag);
                            setState(() => _dragX = next);
                            if (next >= maxDrag - 1) _launch(); // hit the end
                          }
                        : null,
                    onHorizontalDragEnd: enabled && !_launching
                        ? (_) => setState(() {
                              _dragging = false;
                              _dragX = 0; // released early, snap back
                            })
                        : null,
                    onHorizontalDragCancel: enabled && !_launching
                        ? () => setState(() {
                              _dragging = false;
                              _dragX = 0;
                            })
                        : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(AppTheme.rMd),
                      ),
                      child: Icon(
                        Icons.keyboard_double_arrow_right_rounded,
                        color: AppTheme.on(accent),
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final light = AppTheme.isLightMode.value;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradient,
            borderRadius: BorderRadius.circular(AppTheme.rXl),
            border: Border.all(
              color: _pressed
                  ? accent.withOpacity(0.55)
                  : AppTheme.borderDim.withOpacity(0.8),
              width: 1.2,
            ),
            boxShadow: [
              ...AppTheme.softShadow,
              if (_pressed)
                BoxShadow(
                  color: accent.withOpacity(0.18),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Stack(
            children: [
              // Hero glow + oversized icon (stands in for the product image).
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withOpacity(light ? 0.16 : 0.22),
                        accent.withOpacity(0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 18,
                top: 18,
                child: Icon(
                  widget.icon,
                  size: 92,
                  color: accent.withOpacity(light ? 0.14 : 0.18),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [accent, accent.withOpacity(0.65)],
                            ),
                            borderRadius: BorderRadius.circular(AppTheme.rMd),
                            boxShadow: AppTheme.glow(accent, strength: 0.35),
                          ),
                          child: Icon(
                            widget.icon,
                            color: AppTheme.on(accent),
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                // t1,t2
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.display(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textHi,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textMid,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: widget.statusColor.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PulseDot(
                                color: widget.statusColor,
                                size: 6,
                                pulse: widget.status == 'READY',
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.status,
                                style: AppTheme.body(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: widget.statusColor,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Reference-style progress accent bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: Stack(
                        children: [
                          Container(height: 5, color: AppTheme.borderDim),
                          FractionallySizedBox(
                            widthFactor: widget.status == 'READY' ? 1.0 : 0.4,
                            child: Container(
                              height: 5,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [accent.withOpacity(0.7), accent],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.description,
                      style: AppTheme.body(
                        fontSize: 12.5,
                        color: AppTheme.textMid,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        GcsChip(label: widget.code, color: accent),
                        GcsChip(label: widget.tag, color: widget.tagColor),
                        ...widget.specs.map(
                          (s) => GcsChip(label: s, color: AppTheme.textMid),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildLaunchPill(accent, light),
//                     // "Slide to …"-style launch pill (visual only — the
//                     // whole card remains the tap target, as before).
//                     Container(
//                       height: 52,
//                       padding: const EdgeInsets.all(5),
//                       decoration: BoxDecoration(
//                         color: AppTheme.bgRaised.withOpacity(light ? 0.6 : 0.4),
//                         borderRadius: BorderRadius.circular(AppTheme.rLg),
//                         border: Border.all(color: AppTheme.borderMid),
//                       ),
//                     //   child: Row(
//                     //     children: [
//                     //       Container(
//                     //         width: 52,
//                     //         decoration: BoxDecoration(
//                     //           color: accent,
//                     //           borderRadius: BorderRadius.circular(AppTheme.rMd),
//                     //         ),
//                     //         child: Icon(
//                     //           Icons.keyboard_double_arrow_right_rounded,
//                     //           color: AppTheme.on(accent),
//                     //           size: 22,
//                     //         ),
                            
//                     //       ),
//                     //       Expanded(
//                     //         child: Center(
//                     //           child: Text(
//                     //             'Launch ${widget.title}',
//                     //             maxLines: 1,
//                     //             overflow: TextOverflow.ellipsis,
//                     //             style: AppTheme.body(
//                     //               fontSize: 14,
//                     //               fontWeight: FontWeight.w700,
//                     //               color: AppTheme.textHi,
//                     //             ),
//                     //           ),
//                     //         ),
//                     //         // onTap: () => Navigator.push(
//                     //         //   context,
//                     //         //   MaterialPageRoute(
//                     //         //     builder: (_) => const TasksScreen(),
//                     //         //     ),
//                     //         //     ),
//                     //       ),
//                     //       const SizedBox(width: 52),
                          
//                     //     ],
//                     //   ),
//                     // ),



//                     child: GestureDetector(
//                       behavior: HitTestBehavior.opaque,
//                       onTap: () => Navigator.push(
//                         context,
//                         MaterialPageRoute(builder: (_) => const TasksScreen()),
//                       ),

//                       child: Row(
//                         children: [
//                           Container(
//                             width: 52,
//                             alignment: Alignment.center,
//                             decoration: BoxDecoration(
//                               color: accent,
//                               borderRadius: BorderRadius.circular(AppTheme.rMd),
//                             ),
//                             child: Icon(
//                               Icons.keyboard_double_arrow_right_rounded,
//                               color: AppTheme.on(accent),
//                               size: 22,
//                             ),
//                           ),
//                           Expanded(
//                             child: Center(
//                               child: Text(
//                                 // t1,t2
//                                 'Launch ${widget.title}',
//                                 maxLines: 1,
//                                 overflow: TextOverflow.ellipsis,
//                                 style: AppTheme.body(
//                                   fontSize: 14,
//                                   fontWeight: FontWeight.w700,
//                                   color: AppTheme.textHi,
//                                 ),
//                               ),
//                             ),
//                           ),
//                           const SizedBox(width: 52),
//                         ],
//                       ),
//                     ),

//                     // icon movement

//                     // child: GestureDetector(
//                     //     behavior: HitTestBehavior.opaque,
//                     //     onTap: () async {
//                     //       if (_launching) return;
//                     //       setState(() => _launching = true);          // icon slides right
//                     //       await Future.delayed(const Duration(milliseconds: 280));
//                     //       if (!mounted) return;
//                     //       await Navigator.push(
//                     //         context,
//                     //         MaterialPageRoute(builder: (_) => const TasksScreen()),
//                     //       );
//                     //       if (mounted) setState(() => _launching = false); // reset when you come back
//                     //     },
//                     //     child: Row(
//                     //       children: [
//                     //         Container(
//                     //           width: 52,
//                     //           padding: const EdgeInsets.symmetric(horizontal: 8),
//                     //           decoration: BoxDecoration(
//                     //             color: accent,
//                     //             borderRadius: BorderRadius.circular(AppTheme.rMd),
//                     //           ),
//                     //           child: AnimatedAlign(
//                     //             duration: const Duration(milliseconds: 260),
//                     //             curve: Curves.easeOutCubic,
//                     //             alignment: _launching ? Alignment.centerRight : Alignment.center,
//                     //             child: Icon(
//                     //               Icons.keyboard_double_arrow_right_rounded,
//                     //               color: AppTheme.on(accent),
//                     //               size: 22,
//                     //             ),
//                     //           ),
//                     //         ),
//                     //         Expanded(
//                     //           child: Center(
//                     //             child: Text(
//                     //               'Launch ${widget.title}',
//                     //               maxLines: 1,
//                     //               overflow: TextOverflow.ellipsis,
//                     //               style: AppTheme.body(
//                     //                 fontSize: 14,
//                     //                 fontWeight: FontWeight.w700,
//                     //                 color: AppTheme.textHi,
//                     //               ),
//                     //             ),
//                     //           ),
//                     //         ),
//                     //         const SizedBox(width: 52),
//                     //       ],
//                     //     ),
//                     //   ),

// // swipe right
                  
//                       // child: GestureDetector(
//                       //   behavior: HitTestBehavior.opaque,
//                       //   // onTap: () async {
//                       //   //   if (_launching) return;
//                       //   //   setState(() => _launching = true);            // box slides right
//                       //   //   await Future.delayed(const Duration(milliseconds: 350));
//                       //   //   if (!mounted) return;
//                       //   //   await Navigator.push(
//                       //   //     context,
//                       //   //     MaterialPageRoute(builder: (_) => const TasksScreen()),
//                       //   //   );
//                       //   //   if (mounted) setState(() => _launching = false); // slide back on return
//                       //   // },
//                       //   onTap: () async {
//                       //     if (widget.onLaunch == null || _launching) return;
//                       //     setState(() => _launching = true);            // box slides right
//                       //     await Future.delayed(const Duration(milliseconds: 350));
//                       //     if (!mounted) return;
//                       //     await widget.onLaunch!();
//                       //     if (mounted) setState(() => _launching = false); // slide back on return
//                       //   },

//                       //   child: LayoutBuilder(
//                       //     builder: (context, constraints) {
//                       //       const double boxW = 52;
//                       //       return Stack(
//                       //         children: [
//                       //           // Text stays still underneath
//                       //           Positioned.fill(
//                       //             child: Padding(
//                       //               padding: const EdgeInsets.symmetric(horizontal: boxW),
//                       //               child: Center(
//                       //                 child: Text(
//                       //                   'Launch ${widget.title}',
//                       //                   maxLines: 1,
//                       //                   overflow: TextOverflow.ellipsis,
//                       //                   style: AppTheme.body(
//                       //                     fontSize: 14,
//                       //                     fontWeight: FontWeight.w700,
//                       //                     color: AppTheme.textHi,
//                       //                   ),
//                       //                 ),
//                       //               ),
//                       //             ),
//                       //           ),

//                       //           // The whole icon box slides over the text
//                       //           AnimatedPositioned(
//                       //             duration: const Duration(milliseconds: 320),
//                       //             curve: Curves.easeInOutCubic,
//                       //             left: _launching ? constraints.maxWidth - boxW : 0,
//                       //             top: 0,
//                       //             bottom: 0,
//                       //             width: boxW,
//                       //             child: Container(
//                       //               alignment: Alignment.center,
//                       //               decoration: BoxDecoration(
//                       //                 color: accent,
//                       //                 borderRadius: BorderRadius.circular(AppTheme.rMd),
//                       //               ),
//                       //               child: Icon(
//                       //                 Icons.keyboard_double_arrow_right_rounded,
//                       //                 color: AppTheme.on(accent),
//                       //                 size: 22,
//                       //               ),
//                       //             ),
//                       //           ),
//                       //         ],
//                       //       );
//                       //     },
//                       //   ),
//                       // ),
//                     )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FadeSlide extends StatelessWidget {
  final Animation<double> anim;
  final Widget child;

  const _FadeSlide({required this.anim, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (_, c) => Opacity(
        opacity: anim.value,
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - anim.value)),
          child: c,
        ),
      ),
      child: child,
    );
  }
}
