import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

class GlassNavItem {
  const GlassNavItem(this.icon, this.activeIcon, this.label);

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// iOS 26 Liquid Glass 悬浮胶囊导航栏：
/// 强模糊 + 饱和度提升的玻璃材质、镜面高光描边，
/// 选中态是一颗会滑动的玻璃药丸，切换时带触感反馈。
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({super.key, required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const items = <GlassNavItem>[
    GlassNavItem(
      CupertinoIcons.square_grid_2x2,
      CupertinoIcons.square_grid_2x2_fill,
      '概览',
    ),
    GlassNavItem(
      CupertinoIcons.desktopcomputer,
      CupertinoIcons.desktopcomputer,
      '设备',
    ),
    GlassNavItem(CupertinoIcons.gear_alt, CupertinoIcons.gear_alt_fill, '设置'),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(34);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        bottomInset > 0 ? bottomInset + 2 : 16,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: dark
                  ? Colors.black.withValues(alpha: 0.5)
                  : const Color(0xFF2E4A7A).withValues(alpha: 0.2),
              blurRadius: 34,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: AppTheme.glassFilter(sigma: 26, saturation: 1.7),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? [
                          Colors.white.withValues(alpha: 0.16),
                          Colors.white.withValues(alpha: 0.06),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.62),
                          Colors.white.withValues(alpha: 0.34),
                        ],
                ),
                borderRadius: radius,
                border: Border.all(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.24)
                      : Colors.white.withValues(alpha: 0.95),
                  width: 0.8,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth = constraints.maxWidth / items.length;
                  return Stack(
                    children: [
                      // 顶部镜面高光线。
                      Positioned(
                        left: 34,
                        right: 34,
                        top: 0,
                        height: 1.4,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0),
                                Colors.white.withValues(
                                  alpha: dark ? 0.6 : 0.95,
                                ),
                                Colors.white.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // 滑动的选中玻璃药丸。
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        left: itemWidth * index + 6,
                        top: 7,
                        width: itemWidth - 12,
                        height: 54,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(27),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                scheme.primary.withValues(
                                  alpha: dark ? 0.42 : 0.24,
                                ),
                                scheme.primary.withValues(
                                  alpha: dark ? 0.24 : 0.13,
                                ),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(
                                alpha: dark ? 0.28 : 0.75,
                              ),
                              width: 0.8,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: List.generate(items.length, (i) {
                          final item = items[i];
                          final selected = i == index;
                          final color = selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant.withValues(alpha: 0.85);
                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (i != index) {
                                  HapticFeedback.selectionClick();
                                  onChanged(i);
                                }
                              },
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    scale: selected ? 1.08 : 1,
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      selected ? item.activeIcon : item.icon,
                                      size: 24,
                                      color: color,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      height: 1.1,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
