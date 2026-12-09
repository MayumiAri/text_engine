import 'text_span.dart';

/// 剧情回看日志条目分类：仅收录有叙事阅读价值的内容，天然隔离主场景 HUD 与商店/地图按钮刷屏。
enum LogEntryKind {
  /// 行动或剧情章节分隔头（如「执行行动 · 嘉年华红毯整活」「剧情 · 星港晨雾」）。
  chapter,

  /// 角色台词（来自 `Say` 节点）。
  dialogue,

  /// 旁白与剧情描述（来自 `Narrate` 节点）。
  narration,

  /// 玩家做出的剧情分支选项（来自 `Menu` 节点）。
  choice,

  /// 属性检定记录（来自 `CheckNode` 节点）。
  check,

  /// 剧情事件提示块或关键获得通知（来自 `Notice` / 物品获得）。
  notice,
}

/// 单条结构化剧情回看记录（完整支持 JSON 存档序列化与反序列化）。
class LogEntry {
  final int id;
  final LogEntryKind kind;
  final String? speaker;
  final EngineColor? speakerColor;
  final String text;
  final String? detail;
  final int day;
  final String dateLabel;
  final String timeLabel;
  final String locationName;
  final int turnCount;

  const LogEntry({
    required this.id,
    required this.kind,
    required this.text,
    this.speaker,
    this.speakerColor,
    this.detail,
    this.day = 1,
    this.dateLabel = '',
    this.timeLabel = '',
    this.locationName = '',
    this.turnCount = 0,
  });

  factory LogEntry.fromJson(Map<String, dynamic> json) {
    final kindName = (json['kind'] as String?) ?? 'narration';
    final kind = LogEntryKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => LogEntryKind.narration,
    );
    final colorName = json['speakerColor'] as String?;
    EngineColor? speakerColor;
    if (colorName != null && colorName.isNotEmpty) {
      for (final c in EngineColor.values) {
        if (c.name == colorName) {
          speakerColor = c;
          break;
        }
      }
    }
    return LogEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      kind: kind,
      speaker: json['speaker'] as String?,
      speakerColor: speakerColor,
      text: (json['text'] as String?) ?? '',
      detail: json['detail'] as String?,
      day: (json['day'] as num?)?.toInt() ?? 1,
      dateLabel: (json['dateLabel'] as String?) ?? '',
      timeLabel: (json['timeLabel'] as String?) ?? '',
      locationName: (json['locationName'] as String?) ?? '',
      turnCount: (json['turnCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'kind': kind.name,
        if (speaker != null) 'speaker': speaker,
        if (speakerColor != null) 'speakerColor': speakerColor!.name,
        'text': text,
        if (detail != null) 'detail': detail,
        'day': day,
        'dateLabel': dateLabel,
        'timeLabel': timeLabel,
        'locationName': locationName,
        'turnCount': turnCount,
      };
}

/// 随存档持久化的有界剧情对话回看缓冲区（环形截断，防止长周目存档无限膨胀）。
class DialogueLog {
  int _maxEntries;
  int _nextId = 1;
  final List<LogEntry> _entries = <LogEntry>[];

  DialogueLog({int maxEntries = 300})
      : _maxEntries = maxEntries < 0 ? 0 : maxEntries;

  int get maxEntries => _maxEntries;

  int get length => _entries.length;

  bool get isEmpty => _entries.isEmpty;

  bool get isNotEmpty => _entries.isNotEmpty;

  List<LogEntry> get entries => List<LogEntry>.unmodifiable(_entries);

  /// 动态调整容量上限（例如游戏在 `GameUiConfig.maxLogEntries` 中修改配置后立即生效）。
  void setMaxEntries(int limit) {
    _maxEntries = limit < 0 ? 0 : limit;
    _trimIfNeeded();
  }

  /// 追加一条结构化日志；当容量设为 0 或正文为空时自动忽略。
  void add({
    required LogEntryKind kind,
    required String text,
    String? speaker,
    EngineColor? speakerColor,
    String? detail,
    int day = 1,
    String dateLabel = '',
    String timeLabel = '',
    String locationName = '',
    int turnCount = 0,
  }) {
    if (_maxEntries <= 0) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _entries.add(
      LogEntry(
        id: _nextId++,
        kind: kind,
        speaker: speaker,
        speakerColor: speakerColor,
        text: trimmed,
        detail: detail?.trim().isEmpty == true ? null : detail?.trim(),
        day: day,
        dateLabel: dateLabel,
        timeLabel: timeLabel,
        locationName: locationName,
        turnCount: turnCount,
      ),
    );
    _trimIfNeeded();
  }

  void clear() {
    _entries.clear();
    _nextId = 1;
  }

  List<Map<String, dynamic>> toJsonList() =>
      _entries.map((e) => e.toJson()).toList();

  void loadFromJsonList(List<dynamic>? rawList) {
    _entries.clear();
    _nextId = 1;
    if (rawList == null || rawList.isEmpty) return;
    int maxSeenId = 0;
    for (final item in rawList) {
      if (item is Map) {
        final entry = LogEntry.fromJson(Map<String, dynamic>.from(item));
        _entries.add(entry);
        if (entry.id > maxSeenId) {
          maxSeenId = entry.id;
        }
      }
    }
    _nextId = maxSeenId + 1;
    _trimIfNeeded();
  }

  void _trimIfNeeded() {
    if (_maxEntries <= 0) {
      _entries.clear();
      return;
    }
    if (_entries.length > _maxEntries) {
      _entries.removeRange(0, _entries.length - _maxEntries);
    }
  }
}
