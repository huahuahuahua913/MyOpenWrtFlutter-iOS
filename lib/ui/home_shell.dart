import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'pages/dashboard_page.dart';
import 'pages/devices_page.dart';
import 'pages/openclash_page.dart';
import 'pages/openconnect_page.dart';
import 'pages/services_page.dart';
import 'pages/settings_page.dart';
import 'theme.dart';
import 'widgets/glass_nav_bar.dart';

/// 应用主框架：内容区 + 毛玻璃底部导航。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// 已访问过的标签页；首次访问才创建，之后复用状态避免重复请求路由器。
  final Set<int> _visited = <int>{0};

  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  void _openServices() {
    Navigator.of(
      context,
    ).push(CupertinoPageRoute(builder: (_) => const ServicesPage()));
  }

  void _openOpenClash() {
    Navigator.of(
      context,
    ).push(CupertinoPageRoute(builder: (_) => const OpenClashPage()));
  }

  void _openOpenConnect() {
    Navigator.of(
      context,
    ).push(CupertinoPageRoute(builder: (_) => const OpenConnectPage()));
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return DashboardPage(
          active: _index == 0,
          onOpenSettings: () => _select(2),
          onOpenServices: _openServices,
          onOpenOpenClash: _openOpenClash,
          onOpenOpenConnect: _openOpenConnect,
        );
      case 1:
        return DevicesPage(active: _index == 1);
      default:
        return const SettingsPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground()),
          Positioned.fill(
            child: IndexedStack(
              index: _index,
              children: List.generate(
                3,
                (i) => _visited.contains(i)
                    ? _buildPage(i)
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: GlassNavBar(index: _index, onChanged: _select),
    );
  }
}
