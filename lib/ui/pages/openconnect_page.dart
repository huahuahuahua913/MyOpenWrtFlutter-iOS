import 'package:flutter/material.dart';

import '../../api/router_api.dart';
import '../../models/models.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/glass.dart';

/// 支持的 OpenConnect 协议选项（值 -> 显示名）。
const Map<String, String> _kVpnProtocols = {
  'anyconnect': 'AnyConnect / Cisco',
  'nc': 'Juniper Network Connect',
  'gp': 'Palo Alto GlobalProtect',
  'pulse': 'Pulse Connect Secure',
  'f5': 'F5 BIG-IP',
  'fortinet': 'Fortinet',
  'array': 'Array Networks',
};

/// OpenConnect 页：Cisco AnyConnect 等 VPN 连接的管理与启停。
class OpenConnectPage extends StatefulWidget {
  const OpenConnectPage({super.key});

  @override
  State<OpenConnectPage> createState() => _OpenConnectPageState();
}

class _OpenConnectPageState extends State<OpenConnectPage> {
  final _api = RouterApi.instance;

  List<OpenConnectProfile>? _profiles;
  String? _error;
  bool _loading = true;
  bool _busy = false;

  /// 正在连接/断开的接口 sid，用于单独禁用对应开关。
  String? _togglingSid;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profiles = await _api.getOpenConnect();
      if (!mounted) return;
      setState(() {
        _profiles = profiles;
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

  @override
  Widget build(BuildContext context) {
    return GlassPage(
      title: 'OpenConnect',
      actions: [
        IconButton(
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
          tooltip: '刷新',
        ),
      ],
      child: RefreshIndicator(
        onRefresh: _load,
        color: AppTheme.accent,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            if (_loading && _profiles == null)
              const GlassCard(
                child: SizedBox(
                  height: 160,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                ),
              )
            else if (_profiles == null)
              GlassCard(
                child: EmptyView(
                  icon: Icons.vpn_lock_outlined,
                  text: _error ?? '未检测到 OpenConnect',
                  action: FilledButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('重新检测'),
                  ),
                ),
              )
            else
              ..._buildContent(_profiles!),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContent(List<OpenConnectProfile> profiles) {
    final connected = profiles.where((p) => p.running).length;
    return [
      GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusDot(active: connected > 0, size: 10),
                const SizedBox(width: 8),
                Text(
                  connected > 0 ? '已连接' : '未连接',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: connected > 0
                        ? const Color(0xFF27C281)
                        : AppTheme.textSecondary(context),
                  ),
                ),
                const Spacer(),
                BadgeChip(
                  '$connected / ${profiles.length} 在线',
                  color: AppTheme.accent,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            InfoRow('配置数量', '${profiles.length}'),
            InfoRow('已连接', '$connected'),
          ],
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AppTheme.accent,
          side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: _busy ? null : () => _showProfileDialog(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('添加配置'),
      ),
      const SectionTitle('配置列表'),
      if (profiles.isEmpty)
        GlassCard(
          child: EmptyView(
            icon: Icons.playlist_add_rounded,
            text: '还没有 OpenConnect 配置，点击上方「添加配置」填入 VPN 服务器信息',
            action: FilledButton.icon(
              onPressed: () => _showProfileDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('添加配置'),
            ),
          ),
        )
      else
        for (final p in profiles) ...[
          _ProfileCard(
            profile: p,
            enabled: !_busy,
            toggling: _togglingSid == p.sid,
            onToggle: (v) => _toggle(p, v),
            onEdit: () => _showProfileDialog(p),
            onDelete: () => _delete(p),
          ),
          const SizedBox(height: 10),
        ],
    ];
  }

  Future<void> _toggle(OpenConnectProfile p, bool up) async {
    setState(() {
      _busy = true;
      _togglingSid = p.sid;
    });
    try {
      await _api.setOpenConnectUp(p.sid, up);
      if (!mounted) return;
      showToast(context, up ? '正在连接 ${p.sid}…' : '${p.sid} 已断开');
      // ifup/ifdown 为异步触发，轮询等待隧道真正建立/拆除后再刷新
      final profiles = await _api.waitOpenConnect(p.sid, up);
      if (!mounted) return;
      setState(() => _profiles = profiles);
    } catch (e) {
      if (!mounted) return;
      showToast(
        context,
        '${up ? '连接' : '断开'}失败：${e is ApiException ? e.message : e}',
      );
      await _load();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _togglingSid = null;
        });
      }
    }
  }

  Future<void> _showProfileDialog([OpenConnectProfile? existing]) async {
    final result = await showDialog<_ProfileResult>(
      context: context,
      builder: (_) => _ProfileDialog(
        existing: existing,
        all: _profiles ?? const <OpenConnectProfile>[],
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      if (existing == null) {
        await _api.addOpenConnectProfile(
          name: result.name,
          uri: result.uri,
          username: result.username,
          password: result.password,
          vpnProtocol: result.vpnProtocol,
          authgroup: result.authgroup,
          defaultroute: result.defaultroute,
          mtu: result.mtu,
        );
      } else {
        await _api.updateOpenConnectProfile(
          existing.sid,
          uri: result.uri,
          username: result.username,
          password: result.changePassword ? result.password : null,
          vpnProtocol: result.vpnProtocol,
          authgroup: result.authgroup,
          defaultroute: result.defaultroute,
          mtu: result.mtu,
        );
      }
      if (!mounted) return;
      showToast(context, existing == null ? '配置已添加' : '配置已保存');
      await _load();
    } catch (e) {
      if (!mounted) return;
      showToast(context, '保存失败：${e is ApiException ? e.message : e}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(OpenConnectProfile p) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除配置',
      message: '确定删除 OpenConnect 配置「${p.sid}」吗？此操作不可恢复。',
      confirmText: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await _api.deleteOpenConnectProfile(p.sid);
      if (!mounted) return;
      showToast(context, '配置已删除');
      await _load();
    } catch (e) {
      if (!mounted) return;
      showToast(context, '删除失败：${e is ApiException ? e.message : e}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.enabled,
    required this.toggling,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final OpenConnectProfile profile;
  final bool enabled;
  final bool toggling;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.textSecondary(context);
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppTheme.accent.withValues(alpha: 0.14),
                ),
                child: const Icon(
                  Icons.vpn_lock_rounded,
                  size: 18,
                  color: AppTheme.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.sid,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        BadgeChip(profile.protocolDisplay, color: AppTheme.secondary),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      profile.serverDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: secondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (toggling)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Transform.scale(
                  scale: 0.78,
                  child: Switch.adaptive(
                    value: profile.running,
                    activeTrackColor: AppTheme.accent,
                    onChanged: enabled ? onToggle : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              BadgeChip(
                profile.running ? '已连接' : (profile.disabled ? '已禁用' : '未连接'),
                color: profile.running
                    ? const Color(0xFF27C281)
                    : profile.disabled
                        ? const Color(0xFF9AA3B2)
                        : const Color(0xFFE8A33D),
              ),
              if (profile.running && profile.ipv4Addr != null) ...[
                const SizedBox(width: 6),
                BadgeChip(
                  profile.ipv4Addr!,
                  color: AppTheme.primary,
                  icon: Icons.lan_rounded,
                ),
              ],
              const Spacer(),
              TextButton.icon(
                onPressed: enabled ? onEdit : null,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('编辑', style: TextStyle(fontSize: 12.5)),
              ),
              TextButton.icon(
                onPressed: enabled ? onDelete : null,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFD64545),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('删除', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileResult {
  const _ProfileResult({
    required this.name,
    required this.uri,
    required this.username,
    required this.password,
    required this.changePassword,
    required this.vpnProtocol,
    required this.authgroup,
    required this.defaultroute,
    required this.mtu,
  });

  final String name;
  final String uri;
  final String username;
  final String password;
  final bool changePassword;
  final String vpnProtocol;
  final String? authgroup;
  final bool defaultroute;
  final String? mtu;
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.existing, required this.all});

  final OpenConnectProfile? existing;
  final List<OpenConnectProfile> all;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final TextEditingController _nameCtrl = TextEditingController(
    text: widget.existing?.sid ?? '',
  );
  late final TextEditingController _uriCtrl = TextEditingController(
    text: widget.existing?.uri ?? '',
  );
  late final TextEditingController _userCtrl = TextEditingController(
    text: widget.existing?.username ?? '',
  );
  late final TextEditingController _pwdCtrl = TextEditingController();
  late final TextEditingController _groupCtrl = TextEditingController(
    text: widget.existing?.authgroup ?? '',
  );
  late final TextEditingController _mtuCtrl = TextEditingController(
    text: widget.existing?.mtu ?? '',
  );

  late String _vpnProtocol =
      widget.existing?.vpnProtocol ?? 'anyconnect';
  late bool _defaultroute = widget.existing?.defaultroute == '1';
  late bool _changePassword = widget.existing == null;

  String? _nameError;
  String? _uriError;
  String? _userError;
  String? _pwdError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _uriCtrl.dispose();
    _userCtrl.dispose();
    _pwdCtrl.dispose();
    _groupCtrl.dispose();
    _mtuCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final isEdit = widget.existing != null;
    final name = _nameCtrl.text.trim();
    final uri = _uriCtrl.text.trim();
    final username = _userCtrl.text.trim();
    final password = _pwdCtrl.text;

    setState(() {
      _nameError = null;
      _uriError = null;
      _userError = null;
      _pwdError = null;

      if (!isEdit) {
        if (name.isEmpty) {
          _nameError = '请输入接口名';
        } else if (!RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]{0,15}$').hasMatch(name)) {
          _nameError = '以字母/下划线开头，仅含字母数字下划线，最长 16 位';
        } else if (widget.all.any((p) => p.sid == name)) {
          _nameError = '接口名已存在';
        }
      }
      if (uri.isEmpty) {
        _uriError = '请输入 VPN 服务器地址';
      } else if (uri.contains(RegExp(r'\s'))) {
        _uriError = '地址不能包含空白字符';
      }
      if (username.isEmpty) _userError = '请输入用户名';
      if (isEdit ? _changePassword && password.isEmpty : password.isEmpty) {
        _pwdError = '请输入密码';
      }
    });
    if (_nameError != null ||
        _uriError != null ||
        _userError != null ||
        _pwdError != null) {
      return;
    }
    Navigator.pop(
      context,
      _ProfileResult(
        name: name,
        uri: uri,
        username: username,
        password: password,
        changePassword: !isEdit || _changePassword,
        vpnProtocol: _vpnProtocol,
        authgroup: _groupCtrl.text.trim(),
        defaultroute: _defaultroute,
        mtu: _mtuCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final isEdit = widget.existing != null;
    return AlertDialog(
      backgroundColor: dark ? const Color(0xFF161E30) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        isEdit ? '编辑配置' : '添加配置',
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              enabled: !isEdit,
              decoration: InputDecoration(
                labelText: '接口名',
                hintText: '例如 oc0',
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _uriCtrl,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'VPN 服务器',
                hintText: 'https://vpn.example.com:443/usergroup',
                errorText: _uriError,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _userCtrl,
                    decoration: InputDecoration(
                      labelText: '用户名',
                      errorText: _userError,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _kVpnProtocols.containsKey(_vpnProtocol)
                        ? _vpnProtocol
                        : 'anyconnect',
                    decoration: const InputDecoration(labelText: '协议'),
                    items: _kVpnProtocols.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value,
                                style: const TextStyle(fontSize: 13)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _vpnProtocol = v ?? 'anyconnect'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pwdCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: '密码',
                hintText: isEdit ? '留空表示不修改密码' : '请输入密码',
                errorText: _pwdError,
              ),
            ),
            if (isEdit) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Expanded(
                    child: Text('修改密码', style: TextStyle(fontSize: 13)),
                  ),
                  Switch.adaptive(
                    value: _changePassword,
                    activeTrackColor: AppTheme.primary,
                    onChanged: (v) => setState(() => _changePassword = v),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _groupCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Auth Group（可选）',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _mtuCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'MTU（可选）',
                      hintText: '默认 1406',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Expanded(
                  child: Text('作为默认路由（全局代理）',
                      style: TextStyle(fontSize: 13)),
                ),
                Switch.adaptive(
                  value: _defaultroute,
                  activeTrackColor: AppTheme.primary,
                  onChanged: (v) => setState(() => _defaultroute = v),
                ),
              ],
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }
}
