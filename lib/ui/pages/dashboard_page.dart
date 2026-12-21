import 'package:flutter/material.dart';

import '../../api/router_api.dart';
import '../../models/models.dart';
import '../theme.dart';
import '../../util/format.dart';
import '../widgets/dialogs.dart';
import '../widgets/glass.dart';

/// 概览页：系统状态、负载、内存与快捷操作。
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    this.active = true,
    required this.onOpenSettings,
    required this.onOpenServices,
    required this.onOpenOpenClash,
    required this.onOpenOpenConnect,
  });

  /// 当前是否为可见标签页；从其他标签返回时自动刷新。
  final bool active;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenServices;
  final VoidCallback onOpenOpenClash;
  final VoidCallback onOpenOpenConnect;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _api = RouterApi.instance;

  SystemInfo? _info;
  String? _error;
  bool _loading = true;

  OpenClashConfig? _oc;
  OpenClashSubInfo? _ocSubInfo;
  String? _ocSubInfoError;
  bool _ocSubInfoLoading = false;
  bool _ocBusy = false;

  List<OpenConnectProfile>? _ocnProfiles;
  bool _ocnBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _loadOpenClash();
    _loadOpenConnect();
    try {
      final info = await _api.getSystemInfo();
      if (!mounted) return;
      setState(() {
        _info = info;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadOpenClash() async {
    try {
      final oc = await _api.getOpenClash();
      if (!mounted) return;
      setState(() {
        _oc = oc;
      });
      await _loadOpenClashSubInfo(oc);
    } catch (_) {
      // 未安装 OpenClash 时保留普通入口，不影响概览其他内容
      if (!mounted) return;
      setState(() {
        _oc = null;
        _ocSubInfo = null;
        _ocSubInfoError = null;
        _ocSubInfoLoading = false;
      });
    }
  }

  Future<void> _loadOpenClashSubInfo(OpenClashConfig oc) async {
    OpenClashSubscribe? current;
    for (final s in oc.subscribes) {
      if (s.isCurrent) {
        current = s;
        break;
      }
    }
    final address = current?.address?.trim();
    if (current == null || address == null || address.isEmpty) {
      if (!mounted) return;
      setState(() {
        _ocSubInfo = null;
        _ocSubInfoError = null;
        _ocSubInfoLoading = false;
      });
      return;
    }

    setState(() {
      _ocSubInfoLoading = true;
      _ocSubInfoError = null;
    });
    try {
      final info = await _api.getOpenClashSubInfo(
        address,
        subUa: current.subUa,
      );
      if (!mounted) return;
      setState(() {
        _ocSubInfo = info;
        _ocSubInfoLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ocSubInfo = null;
        _ocSubInfoError = e is ApiException ? e.message : e.toString();
        _ocSubInfoLoading = false;
      });
    }
  }

  Future<void> _toggleOpenClash(bool enable) async {
    if (_ocBusy) return;
    setState(() => _ocBusy = true);
    try {
      await _api.setOpenClashEnabled(enable);
      if (!mounted) return;
      showToast(context, enable ? 'OpenClash 已启动' : 'OpenClash 已停止');
      await Future<void>.delayed(const Duration(milliseconds: 800));
      await _loadOpenClash();
    } catch (e) {
      if (!mounted) return;
      showToast(
        context,
        '${enable ? '启动' : '停止'}失败：${e is ApiException ? e.message : e}',
      );
      await _loadOpenClash();
    } finally {
      if (mounted) setState(() => _ocBusy = false);
    }
  }

  Future<void> _loadOpenConnect() async {
    try {
      final profiles = await _api.getOpenConnect();
      if (!mounted) return;
      setState(() => _ocnProfiles = profiles);
    } catch (_) {
      // 未安装/未配置 OpenConnect 时保留普通入口，不影响概览其他内容
      if (!mounted) return;
      setState(() => _ocnProfiles = null);
    }
  }

  /// 在概览页快捷连接/断开主用 OpenConnect 配置。
  Future<void> _toggleOpenConnect(OpenConnectProfile p, bool up) async {
    if (_ocnBusy) return;
    setState(() => _ocnBusy = true);
    try {
      await _api.setOpenConnectUp(p.sid, up);
      if (!mounted) return;
      showToast(context, up ? '正在连接 OpenConnect…' : 'OpenConnect 已断开');
      // ifup/ifdown 为异步触发，需轮询等待隧道真正建立/拆除后再刷新状态
      final profiles = await _api.waitOpenConnect(p.sid, up);
      if (!mounted) return;
      setState(() => _ocnProfiles = profiles);
    } catch (e) {
      if (!mounted) return;
      showToast(
        context,
        '${up ? '连接' : '断开'}失败：${e is ApiException ? e.message : e}',
      );
      await _loadOpenConnect();
    } finally {
      if (mounted) setState(() => _ocnBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _load,
        color: AppTheme.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
          children: [
            PageHeader(
              title: '概览',
              subtitle: _api.hasSession
                  ? _api.config.displayName
                  : '尚未连接路由器，请先在设置中配置',
              trailing: _CircleIconButton(
                icon: Icons.refresh_rounded,
                onTap: _load,
              ),
            ),
            const SizedBox(height: 18),
            if (_loading && _info == null)
              const _LoadingCard()
            else if (_info == null)
              _ErrorCard(
                message: _error ?? '暂无数据',
                onRetry: _load,
                onSettings: widget.onOpenSettings,
              )
            else
              ..._buildContent(_info!),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContent(SystemInfo info) {
    final memoryPercent = info.memoryTotal <= 0
        ? 0.0
        : (info.memoryUsed / info.memoryTotal).clamp(0.0, 1.0);
    final swapUsed = info.swapTotal - info.swapFree;

    return [
      _HeroCard(info: info),
      if (_error != null) ...[
        const SizedBox(height: 12),
        BadgeChip(
          '刷新失败：$_error',
          color: const Color(0xFFD64545),
          icon: Icons.error_outline_rounded,
        ),
      ],
      const SectionTitle('运行状态'),
      Row(
        children: [
          Expanded(
            child: StatTile(
              icon: Icons.speed_rounded,
              label: '负载1分钟',
              value: Fmt.load(info.load1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              icon: Icons.timeline_rounded,
              label: '负载5分钟',
              value: Fmt.load(info.load5),
              color: AppTheme.secondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              icon: Icons.show_chart_rounded,
              label: '负载15分钟',
              value: Fmt.load(info.load15),
              color: AppTheme.accent,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '内存占用',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text(
                  Fmt.memory(info.memoryTotal, info.memoryUsed),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: memoryPercent,
                minHeight: 8,
                backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(
                  memoryPercent > 0.85
                      ? const Color(0xFFD64545)
                      : AppTheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Divider(),
            InfoRow('Swap', Fmt.memory(info.swapTotal, swapUsed)),
          ],
        ),
      ),
      const SectionTitle('快捷操作'),
      ActionTile(
        icon: Icons.tune_rounded,
        label: '服务与插件管理',
        sublabel: '启停 / 重启 / 开机自启',
        color: AppTheme.primary,
        onTap: widget.onOpenServices,
      ),
      const SizedBox(height: 10),
      if (_oc != null)
        _buildOpenClashCard(_oc!)
      else
        ActionTile(
          icon: Icons.shield_moon_rounded,
          label: 'OpenClash 订阅',
          sublabel: '管理订阅地址与更新配置',
          color: AppTheme.secondary,
          onTap: widget.onOpenOpenClash,
        ),
      const SizedBox(height: 10),
      if (_ocnProfiles != null && _ocnProfiles!.isNotEmpty)
        _buildOpenConnectCard(_ocnProfiles!)
      else
        ActionTile(
          icon: Icons.vpn_lock_rounded,
          label: 'OpenConnect 配置',
          sublabel: '管理 Cisco AnyConnect VPN 连接',
          color: AppTheme.accent,
          onTap: widget.onOpenOpenConnect,
        ),
      const SectionTitle('系统信息'),
      GlassCard(
        child: Column(
          children: [
            InfoRow('设备型号', info.model),
            InfoRow('固件版本', info.firmwareDisplay),
            InfoRow('内核版本', info.kernel),
            InfoRow('主机名', info.hostname),
            InfoRow('运行时长', Fmt.uptime(info.uptime)),
          ],
        ),
      ),
    ];
  }

  Widget _buildOpenClashCard(OpenClashConfig oc) {
    OpenClashSubscribe? current;
    for (final s in oc.subscribes) {
      if (s.isCurrent) {
        current = s;
        break;
      }
    }
    final running = oc.running;
    final name = current?.name ?? oc.currentConfigName ?? '未选择配置';

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.secondary.withValues(alpha: 0.95),
                      AppTheme.secondary.withValues(alpha: 0.62),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(
                  Icons.shield_moon_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'OpenClash',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusDot(active: running, size: 8),
                        const SizedBox(width: 5),
                        Text(
                          running ? '运行中' : '已停止',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: running
                                ? const Color(0xFF27C281)
                                : AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$name · ${oc.proxyModeDisplay}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_ocBusy)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: running
                        ? const Color(0xFFD64545)
                        : AppTheme.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => _toggleOpenClash(!running),
                  icon: Icon(
                    running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                    size: 17,
                  ),
                  label: Text(
                    running ? '停止' : '启动',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 6),
          _buildQuota(current),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: widget.onOpenOpenClash,
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('订阅管理', style: TextStyle(fontSize: 12.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenConnectCard(List<OpenConnectProfile> profiles) {
    // 主用配置：优先已连接的，否则取第一个
    final primary = profiles.firstWhere(
      (p) => p.running,
      orElse: () => profiles.first,
    );
    final anyConnected = profiles.any((p) => p.running);
    final running = primary.running;
    final connectedCount = profiles.where((p) => p.running).length;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.accent.withValues(alpha: 0.95),
                      AppTheme.accent.withValues(alpha: 0.62),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(
                  Icons.vpn_lock_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'OpenConnect',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusDot(active: anyConnected, size: 8),
                        const SizedBox(width: 5),
                        Text(
                          anyConnected ? '已连接' : '未连接',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: anyConnected
                                ? const Color(0xFF27C281)
                                : AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${primary.sid} · ${primary.protocolDisplay}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_ocnBusy)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: running
                        ? const Color(0xFFD64545)
                        : AppTheme.accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => _toggleOpenConnect(primary, !running),
                  icon: Icon(
                    running ? Icons.close_rounded : Icons.play_arrow_rounded,
                    size: 17,
                  ),
                  label: Text(
                    running ? '断开' : '连接',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 6),
          Text(
            primary.serverDisplay,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
            ),
          ),
          if (profiles.length > 1) ...[
            const SizedBox(height: 4),
            Text(
              '共 ${profiles.length} 个配置，$connectedCount 个在线',
              style: TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
          if (running && primary.ipv4Addr != null) ...[
            const SizedBox(height: 4),
            Text(
              '虚拟地址 ${primary.ipv4Addr}',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF27C281)),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: widget.onOpenOpenConnect,
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('管理', style: TextStyle(fontSize: 12.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuota(OpenClashSubscribe? current) {
    final secondary = AppTheme.textSecondary(context);

    if (_ocSubInfoLoading) {
      return Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Text('正在查询订阅余量…', style: TextStyle(fontSize: 12, color: secondary)),
        ],
      );
    }
    if (_ocSubInfoError != null) {
      return Text(
        _ocSubInfoError!,
        style: TextStyle(fontSize: 12, color: secondary),
      );
    }
    final info = _ocSubInfo;
    if (info == null) {
      return Text(
        current == null ? '当前配置未绑定订阅，无法显示余量' : '暂无余量信息',
        style: TextStyle(fontSize: 12, color: secondary),
      );
    }
    if (!info.supported) {
      return Text(
        '该订阅不支持流量查询',
        style: TextStyle(fontSize: 12, color: secondary),
      );
    }

    final percent = info.remainingPercent;
    final percentColor = percent < 10
        ? const Color(0xFFD64545)
        : percent < 30
        ? const Color(0xFFE8A33D)
        : const Color(0xFF27C281);
    final totalText = info.unlimited ? '∞' : Fmt.bytes(info.total ?? 0);
    final usedText = info.used == null ? '—' : Fmt.bytes(info.used!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '订阅余量',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(
              '剩余 ${percent.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: percentColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percent / 100,
            minHeight: 7,
            backgroundColor: percentColor.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation(percentColor),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '已用 $usedText / 共 $totalText',
                style: TextStyle(fontSize: 11.5, color: secondary),
              ),
            ),
            Text(
              _expireText(info),
              style: TextStyle(
                fontSize: 11.5,
                color: info.expired ? const Color(0xFFD64545) : secondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _expireText(OpenClashSubInfo info) {
    if (info.expire == null) return '到期时间未知';
    if (info.expire == 0) return '长期有效';
    final date = DateTime.fromMillisecondsSinceEpoch(info.expire! * 1000);
    final ymd =
        '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    if (info.expired) return '已于 $ymd 到期';
    final days = info.daysLeft;
    return days == null ? '到期 $ymd' : '$ymd · 剩 $days 天';
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.info});

  final SystemInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6), Color(0xFFBF5AF2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.38),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A84FF).withValues(alpha: 0.35),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.router_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.hostname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      info.model,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF7CFFB2),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      '在线',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
          const SizedBox(height: 16),
          Row(
            children: [
              _heroItem('固件', info.release),
              _heroItem('内核', info.kernel),
              _heroItem('运行时长', Fmt.uptime(info.uptime)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroItem(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.glassFill(context),
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.glassBorder(context)),
      ),
      child: IconButton(
        icon: Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        onPressed: onTap,
        tooltip: '刷新',
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const GlassCard(
      child: SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              SizedBox(height: 14),
              Text('正在连接路由器…', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
    required this.onRetry,
    required this.onSettings,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          const SizedBox(height: 8),
          const Icon(
            Icons.cloud_off_rounded,
            size: 40,
            color: Color(0xFF9AA3B2),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('重试'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings_rounded, size: 18),
                  label: const Text('去设置'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
