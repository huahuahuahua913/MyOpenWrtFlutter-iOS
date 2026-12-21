/// 路由器连接配置。
class RouterConnection {
  final String host;
  final int port;
  final String username;
  final String password;
  final bool useHttps;

  const RouterConnection({
    this.host = '192.168.1.1',
    this.port = 80,
    this.username = 'root',
    this.password = '',
    this.useHttps = false,
  });

  String get baseUrl => '${useHttps ? 'https' : 'http'}://$host:$port';

  String get displayName => '${username.isEmpty ? 'root' : username}@$host';
}

/// 系统信息（ubus system info + system board）。
class SystemInfo {
  String model = '—';
  String boardName = '—';
  String release = '—';
  String revision = '—';
  String kernel = '—';
  String hostname = 'OpenWrt';
  int uptime = 0;
  double load1 = 0;
  double load5 = 0;
  double load15 = 0;
  int memoryTotal = 0;
  int memoryFree = 0;
  int memoryShared = 0;
  int memoryBuffered = 0;
  int memoryAvailable = 0;
  int swapTotal = 0;
  int swapFree = 0;

  int get memoryUsed => memoryTotal - memoryAvailable;

  String get firmwareDisplay =>
      revision.isEmpty || revision == '—' ? release : '$release ($revision)';
}

/// 网络接口（ubus network.interface dump）。
class NetworkInterfaceInfo {
  String name = '—';
  String device = '—';
  bool up = false;
  String ipv4Addr = '—';
  String ipv4Mask = '—';
  String ipv6Addr = '—';
  String mac = '—';
  int rxBytes = 0;
  int txBytes = 0;
  int rxPackets = 0;
  int txPackets = 0;
  String proto = '—';

  /// 实时速率，由页面采样计算。
  String rxRate = '—';
  String txRate = '—';
}

/// DHCP 租约（已连接设备）。
class DhcpLease {
  String ip = '';
  String mac = '';
  String hostname = '';
  int expires = 0; // 剩余秒数，0 表示永久
  String? staticSid;
  String? staticIp;
  bool blocked = false;
  String? blockSid;

  String get displayHostname {
    final h = hostname.trim();
    if (h.isEmpty || h == '*') return '(未知)';
    return h;
  }

  String get expiresDisplay {
    if (expires <= 0) return '永久';
    final h = expires ~/ 3600;
    final m = (expires % 3600) ~/ 60;
    if (h > 0) return '$h小时$m分';
    return '$m分钟';
  }
}

class WifiClient {
  String mac = '';
  String hostname = '';
  int signal = 0;
  String connectedTime = '';
}

/// WiFi 设备信息（ubus iwinfo 或 iwinfo 命令）。
class WifiInfo {
  String ifname = '';
  String ssid = '—';
  String encryption = '—';
  bool up = false;
  String channel = '—';
  int signal = 0;
  String mode = '—';
  String country = '—';
  List<WifiClient> clients = [];

  String get signalDisplay => signal == 0 ? '—' : '$signal dBm';
}

/// /etc/config/wireless 中的一个 wifi-iface（AP）配置。
class WirelessConfig {
  String sid = '';
  String ssid = '';
  String key = '';
  String encryption = 'none';
  String device = '—';
  bool disabled = false;

  String get title => ssid.trim().isEmpty ? '(未设置名称)' : ssid;

  String get subtitle {
    final buffer = StringBuffer(device.isEmpty ? '—' : device);
    buffer.write(' · ');
    buffer.write(encryption.isEmpty ? 'none' : encryption);
    if (disabled) buffer.write(' · 已禁用');
    return buffer.toString();
  }
}

/// 服务 / 插件信息（合并 ubus service list 与 rc list）。
class ServiceInfo {
  String name = '';
  bool running = false;
  bool hasInit = false;
  bool enabled = false;
  int pid = 0;
  String command = '';
  int startOrder = 0;
  int instanceCount = 0;

  String get pidDisplay => pid > 0 ? '$pid' : '—';
  String get startOrderDisplay => hasInit ? 'S$startOrder' : '—';
  String get runningText => running ? '运行中' : '已停止';
  String get enabledText => hasInit ? (enabled ? '自启:开' : '自启:关') : '—';
}

/// OpenClash 订阅。
class OpenClashSubscribe {
  String sid = '';
  String? name;
  String? address;
  bool enabled = true;
  String? subUa;
  String? subConvert;
  bool isCurrent = false;
}

/// OpenClash 全局配置 + 订阅列表。
class OpenClashConfig {
  bool enable = false;
  String? proxyMode;
  String? operationMode;
  String? configPath;
  String? httpPort;
  String? socksPort;
  String? mixedPort;
  String? proxyPort;
  String? dnsPort;
  String? cnPort;
  String? coreType;
  String? dashboardType;
  bool running = false;
  List<OpenClashSubscribe> subscribes = [];

  String? get currentConfigName {
    final path = configPath;
    if (path == null || path.isEmpty) return null;
    final slash = path.lastIndexOf('/');
    var base = slash >= 0 ? path.substring(slash + 1) : path;
    final dot = base.lastIndexOf('.');
    if (dot > 0) base = base.substring(0, dot);
    return base;
  }

  String get proxyModeDisplay {
    switch (proxyMode) {
      case 'rule':
        return '规则模式';
      case 'global':
        return '全局模式';
      case 'direct':
        return '直连模式';
      default:
        return proxyMode ?? '—';
    }
  }
}

/// OpenClash 订阅流量信息，解析自订阅响应的 subscription-userinfo 头。
class OpenClashSubInfo {
  OpenClashSubInfo();

  /// 订阅是否返回了流量信息。
  bool supported = false;

  /// 总流量（字节），0 表示不限制。
  int? total;

  /// 已用流量（字节）。
  int? used;

  /// 到期时间（Unix 秒），0 表示长期有效。
  int? expire;

  /// 剩余天数，已过期时为 0。
  int? daysLeft;

  /// 剩余百分比（0-100）。
  double remainingPercent = 0;

  bool get unlimited => supported && (total ?? 0) <= 0;
  bool get longTerm => supported && expire == 0;
  bool get expired => (daysLeft ?? 1) <= 0;

  /// 从 curl 输出的响应头中解析余量信息。
  factory OpenClashSubInfo.parse(String raw, {DateTime? now}) {
    final info = OpenClashSubInfo();
    final line = raw
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .firstWhere(
          (e) => e.toLowerCase().contains('subscription-userinfo'),
          orElse: () => '',
        );
    if (line.isEmpty) return info;

    int? pick(String key) =>
        int.tryParse(RegExp('$key=(\\d+)').firstMatch(line)?.group(1) ?? '');

    final upload = pick('upload');
    final download = pick('download');
    final total = pick('total');
    final expire = pick('expire');
    final used = upload != null && download != null ? upload + download : null;

    info
      ..supported = true
      ..total = total
      ..used = used
      ..expire = expire;

    if (expire != null && expire > 0) {
      final seconds = (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
      final left = ((expire - seconds) / 86400).ceil();
      info.daysLeft = left < 0 ? 0 : left;
    }

    if (used != null && total != null) {
      info.remainingPercent = total > 0
          ? (((total - used) / total) * 100).clamp(0, 100).toDouble()
          : 100;
    } else if (total != null && total > 0) {
      info.remainingPercent = 100;
    }
    return info;
  }
}

/// OpenConnect VPN 配置（/etc/config/network 中 proto=openconnect 的接口段）。
class OpenConnectProfile {
  /// UCI section id，同时也是网络接口名（如 oc0）。
  String sid = '';

  /// VPN 服务器地址（新版选项 uri，兼容旧版 server）。
  String? uri;
  String? username;
  String? password;
  String? password2;

  /// 协议：anyconnect / nc / gp / pulse / f5 / fortinet / array。
  String? vpnProtocol;
  String? authgroup;
  String? serverhash;
  String? proxy;
  String? mtu;

  /// 是否作为默认路由：'1' 全局，'0' 不作为默认路由。
  String? defaultroute;

  /// 接口是否被禁用（netifd disabled）。
  bool disabled = false;

  /// 开机是否自动连接（netifd auto，缺省为开）。
  bool auto = true;

  /// 运行时状态：接口是否已 up（已连接）。
  bool running = false;

  /// 连接后的三层设备名（如 vpn-oc0）。
  String? device;

  /// 连接后获取的 IPv4 地址。
  String? ipv4Addr;

  String get name => sid;

  String get serverDisplay {
    final s = uri?.trim() ?? '';
    return s.isEmpty ? '(未设置服务器)' : s;
  }

  String get protocolDisplay {
    switch (vpnProtocol) {
      case 'anyconnect':
        return 'AnyConnect';
      case 'gp':
        return 'GlobalProtect';
      case 'pulse':
        return 'Pulse';
      case 'nc':
        return 'Network Connect';
      case 'f5':
        return 'F5';
      case 'fortinet':
        return 'Fortinet';
      case 'array':
        return 'Array';
      default:
        return vpnProtocol ?? 'AnyConnect';
    }
  }

  String get defaultrouteDisplay {
    if (defaultroute == '0') return '不作为默认路由';
    if (defaultroute == '1') return '全局默认路由';
    return '默认';
  }
}

