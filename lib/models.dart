/// Modèles de données renvoyés par le backend Vigie.

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

class ServerStatus {
  ServerStatus({
    required this.host,
    required this.uptimeSec,
    required this.cpuCount,
    required this.load,
    required this.memTotal,
    required this.memUsed,
    required this.memUsedPct,
    required this.disks,
  });

  final String host;
  final int uptimeSec;
  final int cpuCount;
  final List<double> load;
  final int memTotal;
  final int memUsed;
  final int memUsedPct;
  final List<DiskInfo> disks;

  factory ServerStatus.fromJson(Map<String, dynamic> j) {
    final mem = (j['mem'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ServerStatus(
      host: (j['host'] ?? '').toString(),
      uptimeSec: _int(j['uptimeSec']),
      cpuCount: _int(j['cpuCount']),
      load: [for (final x in (j['load'] as List? ?? const [])) (x as num).toDouble()],
      memTotal: _int(mem['total']),
      memUsed: _int(mem['used']),
      memUsedPct: _int(mem['usedPct']),
      disks: [for (final d in (j['disks'] as List? ?? const [])) DiskInfo.fromJson(d as Map<String, dynamic>)],
    );
  }
}

class DiskInfo {
  DiskInfo({
    required this.fs,
    required this.size,
    required this.used,
    required this.avail,
    required this.usePct,
    required this.mount,
    required this.isNetwork,
  });

  final String fs;
  final int size;
  final int used;
  final int avail;
  final int usePct;
  final String mount;
  final bool isNetwork;

  factory DiskInfo.fromJson(Map<String, dynamic> j) => DiskInfo(
        fs: (j['fs'] ?? '').toString(),
        size: _int(j['size']),
        used: _int(j['used']),
        avail: _int(j['avail']),
        usePct: _int(j['usePct']),
        mount: (j['mount'] ?? '').toString(),
        isNetwork: j['isNetwork'] == true,
      );
}

class ContainerInfo {
  ContainerInfo({
    required this.id,
    required this.name,
    required this.state,
    required this.status,
    required this.image,
  });

  final String id;
  final String name;
  final String state;
  final String status;
  final String image;

  bool get running => state == 'running';

  factory ContainerInfo.fromJson(Map<String, dynamic> j) => ContainerInfo(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        state: (j['state'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
        image: (j['image'] ?? '').toString(),
      );
}

class CheatItem {
  CheatItem({required this.id, required this.title, required this.command, required this.note});

  String id;
  String title;
  String command;
  String note;

  factory CheatItem.fromJson(Map<String, dynamic> j) => CheatItem(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        command: (j['command'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'command': command, 'note': note};
}
