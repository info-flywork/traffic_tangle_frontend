import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';

class CandyBooster extends StatelessWidget {
  const CandyBooster({
    required this.image,
    required this.label,
    required this.count,
    required this.onTap,
    this.free = false,
    this.highlighted = false,
    this.tilt = 0,
    super.key,
  });

  final String image;
  final String label;
  final int count;
  final bool free;
  final bool highlighted;
  final double tilt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final buy = count <= 0 && !free;
    final badge = buy
        ? '+'
        : free
        ? '∞'
        : '$count';
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label.replaceAll('\n', ' '),
      value: badge,
      selected: highlighted,
      excludeSemantics: true,
      child: AppPressable(
        onTap: onTap,
        scale: 0.91,
        child: AspectRatio(
          aspectRatio: 1,
          child: FittedBox(
            child: SizedBox.square(
              dimension: 84,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: highlighted
                            ? const Color(0xFFED9100)
                            : const Color(0xFF8697BD),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: highlighted
                            ? const [Color(0xFFFFFC91), Color(0xFFFFB608)]
                            : const [Colors.white, Color(0xFFD6E2F8)],
                      ),
                      boxShadow: [
                        if (highlighted)
                          const BoxShadow(
                            color: Color(0xFFFFCE45),
                            blurRadius: 14,
                            spreadRadius: 2,
                          ),
                        const BoxShadow(
                          color: Color(0x427186AB),
                          offset: Offset(0, 4),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.32),
                          radius: 0.82,
                          colors: buy
                              ? const [
                                  Color(0xFFA0E2FF),
                                  Color(0xFF51B5EE),
                                  Color(0xFF1374C0),
                                ]
                              : const [
                                  Color(0xFFC3F939),
                                  Color(0xFF85DC04),
                                  Color(0xFF45B001),
                                  Color(0xFF177907),
                                ],
                          stops: buy ? null : const [0, 0.55, 0.78, 1],
                        ),
                        border: Border.all(
                          color: buy
                              ? const Color(0xFF246EB4)
                              : const Color(0xFF368904),
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    top: 7,
                    left: 8,
                    right: 8,
                    bottom: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0x65FFFFFF),
                          width: 1.4,
                        ),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xAAFFFFFF),
                            Color(0x25FFFFFF),
                            Color(0x00FFFFFF),
                          ],
                          stops: [0, 0.13, 0.6],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 12,
                    child: Transform.rotate(
                      angle: -0.62,
                      child: Container(
                        width: 10,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white70,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    left: 6,
                    right: 8,
                    top: 5,
                    bottom: 9,
                    child: Transform.rotate(
                      angle: tilt,
                      child: Image.asset(
                        image,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: -1,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 27,
                        maxWidth: 50,
                      ),
                      height: 27,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: buy
                              ? const Color(0xFF147439)
                              : const Color(0xFFA20B32),
                          width: 1.3,
                        ),
                        gradient: RadialGradient(
                          center: const Alignment(-0.32, -0.55),
                          radius: 0.88,
                          colors: buy
                              ? const [
                                  Color(0xFFABFB57),
                                  Color(0xFF2BC34F),
                                  Color(0xFF07933E),
                                ]
                              : const [
                                  Color(0xFFFF929F),
                                  Color(0xFFFF3657),
                                  Color(0xFFDB0C31),
                                ],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x5525335B),
                            offset: Offset(0, 2),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            badge,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: buy || free ? 21 : 16,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              shadows: const [
                                Shadow(
                                  color: Color(0x770E173C),
                                  offset: Offset(0, 1.4),
                                ),
                              ],
                            ),
                          ),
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
    );
  }
}
