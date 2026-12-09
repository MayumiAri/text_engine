/// 单月定义：用于公历、奇幻历、季节月制等任意可插拔历法。
class CalendarMonthDef {
  /// 月份显示名（例如 `'1月'`、`'朔月'`、`'初春'`）。
  final String name;

  /// 该月默认天数（必须 >= 1）。
  final int days;

  /// 可选显式季节下标；为 `null` 时按月份位置自动均分到 `CalendarConfig.seasons`。
  final int? seasonIndex;

  const CalendarMonthDef({
    required this.name,
    this.days = 30,
    this.seasonIndex,
  }) : assert(days >= 1, 'CalendarMonthDef.days 必须 >= 1');
}

/// 节假日 / 特殊日期规则：支持固定月日、每周固定星期、周期性日期或完全自定义谓词。
class CalendarHoliday {
  /// 节日唯一标识（可用于事件判定 `ctx.calendar.hasHoliday('tide_festival')`）。
  final String id;

  /// 节日名称（例如 `'星港潮汐节'`、`'元旦'`、`'周日休市'`）。
  final String name;

  /// 节日说明文案（可选）。
  final String description;

  /// 按月日匹配：指定月份（1-based，与 [dayOfMonth] 配合使用）。
  final int? month;

  /// 按月日匹配：指定日期（1-based）。
  final int? dayOfMonth;

  /// 按星期匹配：0-based 星期下标。
  final int? weekdayIndex;

  /// 按周期天数匹配：例如 `everyNDays: 7, cycleOffset: 1` 表示第 1、8、15 天触发。
  final int? everyNDays;

  /// 周期匹配起始偏置（默认 `1`）。
  final int cycleOffset;

  /// 完全自定义匹配函数（返回 `true` 即视为今日节日）。
  final bool Function(CalendarDate date)? matcher;

  const CalendarHoliday({
    required this.id,
    required this.name,
    this.description = '',
    this.month,
    this.dayOfMonth,
    this.weekdayIndex,
    this.everyNDays,
    this.cycleOffset = 1,
    this.matcher,
  });

  /// 判断指定日期 [date] 是否命中该节日规则。
  bool matches(CalendarDate date) {
    if (matcher != null) {
      return matcher!(date);
    }
    bool hasRule = false;
    if (month != null || dayOfMonth != null) {
      hasRule = true;
      if (month != null && date.month != month) return false;
      if (dayOfMonth != null && date.dayOfMonth != dayOfMonth) return false;
    }
    if (weekdayIndex != null) {
      hasRule = true;
      if (date.weekdayIndex != weekdayIndex) return false;
    }
    if (everyNDays != null && everyNDays! > 0) {
      hasRule = true;
      final shifted = date.totalDay - cycleOffset;
      if (shifted < 0 || shifted % everyNDays! != 0) return false;
    }
    return hasRule;
  }
}

/// 重要日程 / 截止日期条目：既可静态声明于 [CalendarConfig]，也可运行期通过 `tx.addSchedule(...)` 动态写入并随存档保存。
class CalendarSchedule {
  /// 日程唯一标识。
  final String id;

  /// 日程标题（例如 `'星港潮汐节'`、`'直播季决赛截止'`）。
  final String title;

  /// 日程备注或提示（可选）。
  final String description;

  /// 按绝对天数定位（对应 `GameState.day`，1-based）。
  final int? targetTotalDay;

  /// 按历法年月日定位（若 [targetYear] 为 null，则匹配最近一次到来的 [targetMonth]/[targetDayOfMonth]）。
  final int? targetYear;
  final int? targetMonth;
  final int? targetDayOfMonth;

  /// 是否已完成或归档。
  final bool completed;

  const CalendarSchedule({
    required this.id,
    required this.title,
    this.description = '',
    this.targetTotalDay,
    this.targetYear,
    this.targetMonth,
    this.targetDayOfMonth,
    this.completed = false,
  });

  CalendarSchedule copyWith({
    String? title,
    String? description,
    int? targetTotalDay,
    int? targetYear,
    int? targetMonth,
    int? targetDayOfMonth,
    bool? completed,
  }) {
    return CalendarSchedule(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      targetTotalDay: targetTotalDay ?? this.targetTotalDay,
      targetYear: targetYear ?? this.targetYear,
      targetMonth: targetMonth ?? this.targetMonth,
      targetDayOfMonth: targetDayOfMonth ?? this.targetDayOfMonth,
      completed: completed ?? this.completed,
    );
  }

  factory CalendarSchedule.fromJson(Map<String, dynamic> json) {
    return CalendarSchedule(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      targetTotalDay: (json['targetTotalDay'] as num?)?.toInt(),
      targetYear: (json['targetYear'] as num?)?.toInt(),
      targetMonth: (json['targetMonth'] as num?)?.toInt(),
      targetDayOfMonth: (json['targetDayOfMonth'] as num?)?.toInt(),
      completed: (json['completed'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'description': description,
        if (targetTotalDay != null) 'targetTotalDay': targetTotalDay,
        if (targetYear != null) 'targetYear': targetYear,
        if (targetMonth != null) 'targetMonth': targetMonth,
        if (targetDayOfMonth != null) 'targetDayOfMonth': targetDayOfMonth,
        'completed': completed,
      };
}

/// 可选分钟级时钟配置：与经典 ERA 离散时段（`上午/下午/夜晚`）无缝双向同步。
class ClockConfig {
  /// 是否启用分钟级时钟展示与推进（默认 `false`，保持经典纯时段模式）。
  final bool enabled;

  /// 一日总分钟数（默认 `1440` = 24 小时；科幻异星题材可自定义如 `1800`）。
  final int minutesPerDay;

  /// 每小时包含分钟数（默认 `60`）。
  final int minutesPerHour;

  /// 开局或跨日默认起始分钟（默认 `480` = `08:00`）。
  final int startMinuteOfDay;

  /// 未显式配置 [slotStartMinutes] 时，每个离散时段推进的分钟跨度（默认 `240` = 4 小时）。
  final int defaultMinutesPerSlot;

  /// 各离散时段对应的起始分钟表（升序，例如 `[420, 780, 1080, 1320]` 对应 `07:00 / 13:00 / 18:00 / 22:00`）。
  final List<int> slotStartMinutes;

  const ClockConfig({
    this.enabled = false,
    this.minutesPerDay = 1440,
    this.minutesPerHour = 60,
    this.startMinuteOfDay = 480,
    this.defaultMinutesPerSlot = 240,
    this.slotStartMinutes = const <int>[],
  }) : assert(minutesPerDay > 0 && minutesPerHour > 0);

  /// 将当日分钟数格式化为 `HH:MM`（例如 `08:30`）。
  String formatClock(int minuteOfDay) {
    final normalized = ((minuteOfDay % minutesPerDay) + minutesPerDay) % minutesPerDay;
    final h = normalized ~/ minutesPerHour;
    final m = normalized % minutesPerHour;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  /// 根据当前分钟数反推对应的离散时段下标。
  int resolveSlotForMinute(int minuteOfDay, int slotCount) {
    if (slotCount <= 0) return 0;
    final normalized = ((minuteOfDay % minutesPerDay) + minutesPerDay) % minutesPerDay;
    if (slotStartMinutes.isNotEmpty) {
      int matched = 0;
      final limit = slotStartMinutes.length < slotCount
          ? slotStartMinutes.length
          : slotCount;
      for (int i = 0; i < limit; i++) {
        if (normalized >= slotStartMinutes[i]) {
          matched = i;
        }
      }
      return matched;
    }
    final span = minutesPerDay / slotCount;
    return (normalized ~/ span).clamp(0, slotCount - 1);
  }

  /// 获取指定离散时段下标对应的标准起始分钟数。
  int startMinuteForSlot(int slotIndex, int slotCount) {
    if (slotCount <= 0) return startMinuteOfDay % minutesPerDay;
    final safeSlot = ((slotIndex % slotCount) + slotCount) % slotCount;
    if (safeSlot < slotStartMinutes.length) {
      return slotStartMinutes[safeSlot] % minutesPerDay;
    }
    return (startMinuteOfDay + safeSlot * defaultMinutesPerSlot) % minutesPerDay;
  }
}

/// 推算后的单日结构化日历日期。
class CalendarDate {
  /// 自开局起累计天数（与 `GameState.day` 一致，1-based）。
  final int totalDay;

  /// 当前年份。
  final int year;

  /// 当前月份（1-based）。
  final int month;

  /// 当前月份显示名。
  final String monthName;

  /// 当月第几天（1-based）。
  final int dayOfMonth;

  /// 当年第几天（1-based）。
  final int dayOfYear;

  /// 星期下标（0-based）。
  final int weekdayIndex;

  /// 星期显示名（若未配置星期表则为空字符串）。
  final String weekdayName;

  /// 是否属于休息日/周末。
  final bool isWeekend;

  /// 自开局起的周次（1-based，按星期长度自动进位）。
  final int weekNumber;

  /// 当前季节下标（0-based）。
  final int seasonIndex;

  /// 当前季节名称（若未配置季节表则为空字符串）。
  final String seasonName;

  const CalendarDate({
    required this.totalDay,
    required this.year,
    required this.month,
    required this.monthName,
    required this.dayOfMonth,
    required this.dayOfYear,
    required this.weekdayIndex,
    required this.weekdayName,
    required this.isWeekend,
    required this.weekNumber,
    required this.seasonIndex,
    required this.seasonName,
  });
}

/// 带倒计时计算结果的日程状态视图。
class CalendarScheduleStatus {
  final CalendarSchedule schedule;

  /// 距离目标日期的剩余天数（`0` 表示今日到期，正数表示剩余天数，负数表示已过期天数）。
  final int daysRemaining;

  const CalendarScheduleStatus({
    required this.schedule,
    required this.daysRemaining,
  });

  bool get isToday => daysRemaining == 0;
  bool get isOverdue => daysRemaining < 0;
  bool get isUpcoming => daysRemaining > 0;
}

/// 供剧情节点、HUD 与 UI 直接读取的完整时空快照（通过 `ctx.calendar` 获取）。
class CalendarSnapshot {
  final CalendarDate date;
  final int timeSlot;
  final String timeSlotName;
  final int minuteOfDay;
  final bool clockEnabled;
  final int hour;
  final int minute;
  final String clockText;
  final String dateLabel;
  final String timeLabel;
  final String fullLabel;
  final List<CalendarHoliday> holidaysToday;
  final List<CalendarScheduleStatus> schedules;

  const CalendarSnapshot({
    required this.date,
    required this.timeSlot,
    required this.timeSlotName,
    required this.minuteOfDay,
    required this.clockEnabled,
    required this.hour,
    required this.minute,
    required this.clockText,
    required this.dateLabel,
    required this.timeLabel,
    required this.fullLabel,
    required this.holidaysToday,
    required this.schedules,
  });

  int get totalDay => date.totalDay;
  int get year => date.year;
  int get month => date.month;
  String get monthName => date.monthName;
  int get dayOfMonth => date.dayOfMonth;
  int get dayOfYear => date.dayOfYear;
  int get weekdayIndex => date.weekdayIndex;
  String get weekdayName => date.weekdayName;
  bool get isWeekend => date.isWeekend;
  int get weekNumber => date.weekNumber;
  int get seasonIndex => date.seasonIndex;
  String get seasonName => date.seasonName;

  /// 今日是否命中任意节日规则。
  bool get isHoliday => holidaysToday.isNotEmpty;

  /// 今日全部节日名称列表。
  List<String> get holidayNames => holidaysToday.map((h) => h.name).toList();

  /// 判断今日是否命中指定 [holidayId]。
  bool hasHoliday(String holidayId) =>
      holidaysToday.any((h) => h.id == holidayId);

  /// 未完成且处于今日或未来的日程（按剩余天数升序排列）。
  List<CalendarScheduleStatus> get upcomingSchedules => schedules
      .where((s) => !s.schedule.completed && s.daysRemaining >= 0)
      .toList();

  /// 查找指定 [scheduleId] 的剩余天数（不存在则返回 `null`）。
  int? daysUntilSchedule(String scheduleId) {
    for (final s in schedules) {
      if (s.schedule.id == scheduleId) return s.daysRemaining;
    }
    return null;
  }
}

/// 两次时间点之间的跨周期变更报告（用于触发 `onDayChanged`/`onWeekChanged`/`onMonthChanged`/`onSeasonChanged`/`onYearChanged`/`onHoliday`）。
class CalendarTransition {
  final CalendarSnapshot previous;
  final CalendarSnapshot current;
  final int daysElapsed;
  final bool dayChanged;
  final bool weekChanged;
  final bool monthChanged;
  final bool seasonChanged;
  final bool yearChanged;
  final List<CalendarHoliday> triggeredHolidays;

  const CalendarTransition({
    required this.previous,
    required this.current,
    required this.daysElapsed,
    required this.dayChanged,
    required this.weekChanged,
    required this.monthChanged,
    required this.seasonChanged,
    required this.yearChanged,
    required this.triggeredHolidays,
  });
}

/// 可插拔历法与时钟总配置（挂载于 `EngineRegistry.calendarConfig`）。
///
/// 内置三种常用构造预设，也支持任意自定义月份长度、星期循环、季节映射、节假日与分钟时钟：
/// - [CalendarConfig.dayCounter]：经典 ERA 纯天数模式（`第 1 天 · 清晨`），默认启用且完全向下兼容旧项目；
/// - [CalendarConfig.gregorian]：标准公历（自动计算闰年与精确星期）；
/// - [CalendarConfig.fantasy]：自定义奇幻/科幻历法（如 `星历 412年`、12×30 天、5 天星周等）。
class CalendarConfig {
  /// 为 `true` 时使用纯天数展示（`第 N 天`），仍可配合星期/节日/日程倒计时使用。
  final bool usePureDayCounter;

  /// 年份前缀（如 `'星历 '`、`''`）。
  final String yearPrefix;

  /// 年份后缀（如 `'年'`）。
  final String yearSuffix;

  /// 开局起始年份。
  final int startYear;

  /// 开局起始月份（1-based）。
  final int startMonth;

  /// 开局起始当月日期（1-based）。
  final int startDay;

  /// 开局第 1 天对应的星期下标（0-based）。
  final int startWeekdayIndex;

  /// 月份定义列表（长度决定每年月数）。
  final List<CalendarMonthDef> months;

  /// 是否启用公历闰年规则（2 月在闰年为 29 天）。
  final bool gregorianLeapYears;

  /// 星期名称表（为空时关闭星期展示与跨周判定）。
  final List<String> weekdays;

  /// 视为休息日/周末的星期下标集合。
  final Set<int> weekendIndices;

  /// 季节名称表（为空时关闭季节展示与换季判定）。
  final List<String> seasons;

  /// 静态节假日规则表。
  final List<CalendarHoliday> holidays;

  /// 静态重要日程/截止日期列表。
  final List<CalendarSchedule> schedules;

  /// 可选分钟级时钟配置。
  final ClockConfig clock;

  /// 自定义日期格式化函数（覆盖默认日期拼接格式）。
  final String Function(CalendarDate date)? dateFormatter;

  /// 自定义时间格式化函数（覆盖默认时钟+时段拼接格式）。
  final String Function(CalendarSnapshot snapshot)? timeFormatter;

  static const List<CalendarMonthDef> _defaultGregorianMonths =
      <CalendarMonthDef>[
    CalendarMonthDef(name: '1月', days: 31, seasonIndex: 3),
    CalendarMonthDef(name: '2月', days: 28, seasonIndex: 3),
    CalendarMonthDef(name: '3月', days: 31, seasonIndex: 0),
    CalendarMonthDef(name: '4月', days: 30, seasonIndex: 0),
    CalendarMonthDef(name: '5月', days: 31, seasonIndex: 0),
    CalendarMonthDef(name: '6月', days: 30, seasonIndex: 1),
    CalendarMonthDef(name: '7月', days: 31, seasonIndex: 1),
    CalendarMonthDef(name: '8月', days: 31, seasonIndex: 1),
    CalendarMonthDef(name: '9月', days: 30, seasonIndex: 2),
    CalendarMonthDef(name: '10月', days: 31, seasonIndex: 2),
    CalendarMonthDef(name: '11月', days: 30, seasonIndex: 2),
    CalendarMonthDef(name: '12月', days: 31, seasonIndex: 3),
  ];

  static const List<String> defaultWeekdays = <String>[
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  static const List<String> defaultSeasons = <String>['春', '夏', '秋', '冬'];

  const CalendarConfig({
    this.usePureDayCounter = false,
    this.yearPrefix = '',
    this.yearSuffix = '年',
    this.startYear = 1,
    this.startMonth = 1,
    this.startDay = 1,
    this.startWeekdayIndex = 0,
    this.months = _defaultGregorianMonths,
    this.gregorianLeapYears = false,
    this.weekdays = defaultWeekdays,
    this.weekendIndices = const <int>{5, 6},
    this.seasons = defaultSeasons,
    this.holidays = const <CalendarHoliday>[],
    this.schedules = const <CalendarSchedule>[],
    this.clock = const ClockConfig(),
    this.dateFormatter,
    this.timeFormatter,
  });

  /// 预设 1：经典 ERA 纯天数模式（默认 `第 N 天`；可按需附加星期、节假日、日程与时钟）。
  const CalendarConfig.dayCounter({
    this.weekdays = const <String>[],
    this.weekendIndices = const <int>{},
    this.seasons = const <String>[],
    this.holidays = const <CalendarHoliday>[],
    this.schedules = const <CalendarSchedule>[],
    this.clock = const ClockConfig(),
    this.startWeekdayIndex = 0,
    this.dateFormatter,
    this.timeFormatter,
  })  : usePureDayCounter = true,
        yearPrefix = '',
        yearSuffix = '',
        startYear = 1,
        startMonth = 1,
        startDay = 1,
        months = const <CalendarMonthDef>[
          CalendarMonthDef(name: '1月', days: 30),
        ],
        gregorianLeapYears = false;

  /// 预设 2：标准公历（自动依据起始年月日计算精确星期与闰年 2 月 29 日）。
  factory CalendarConfig.gregorian({
    int startYear = 2026,
    int startMonth = 1,
    int startDay = 1,
    String yearPrefix = '',
    String yearSuffix = '年',
    List<String> weekdays = defaultWeekdays,
    Set<int> weekendIndices = const <int>{5, 6},
    List<String> seasons = defaultSeasons,
    List<CalendarHoliday> holidays = const <CalendarHoliday>[],
    List<CalendarSchedule> schedules = const <CalendarSchedule>[],
    ClockConfig clock = const ClockConfig(),
    String Function(CalendarDate date)? dateFormatter,
    String Function(CalendarSnapshot snapshot)? timeFormatter,
  }) {
    final safeMonth = startMonth.clamp(1, 12);
    final safeDay = startDay.clamp(1, _gregorianDaysInMonth(startYear, safeMonth));
    // DateTime.weekday: 1=Mon .. 7=Sun -> 转为 0-based (0=周一 .. 6=周日)
    final weekday0 = DateTime.utc(startYear, safeMonth, safeDay).weekday - 1;
    return CalendarConfig(
      usePureDayCounter: false,
      yearPrefix: yearPrefix,
      yearSuffix: yearSuffix,
      startYear: startYear,
      startMonth: safeMonth,
      startDay: safeDay,
      startWeekdayIndex: weekday0,
      months: _defaultGregorianMonths,
      gregorianLeapYears: true,
      weekdays: weekdays,
      weekendIndices: weekendIndices,
      seasons: seasons,
      holidays: holidays,
      schedules: schedules,
      clock: clock,
      dateFormatter: dateFormatter,
      timeFormatter: timeFormatter,
    );
  }

  /// 预设 3：奇幻 / 科幻自定义历法（默认 12 个月 × 30 天，支持任意自定义月名、季名与星周长度）。
  factory CalendarConfig.fantasy({
    String yearPrefix = '历元 ',
    String yearSuffix = '年',
    int startYear = 1,
    int startMonth = 1,
    int startDay = 1,
    int startWeekdayIndex = 0,
    List<CalendarMonthDef>? months,
    List<String> weekdays = defaultWeekdays,
    Set<int> weekendIndices = const <int>{5, 6},
    List<String> seasons = defaultSeasons,
    List<CalendarHoliday> holidays = const <CalendarHoliday>[],
    List<CalendarSchedule> schedules = const <CalendarSchedule>[],
    ClockConfig clock = const ClockConfig(),
    String Function(CalendarDate date)? dateFormatter,
    String Function(CalendarSnapshot snapshot)? timeFormatter,
  }) {
    final resolvedMonths = months ??
        const <CalendarMonthDef>[
          CalendarMonthDef(name: '初春月', days: 30, seasonIndex: 0),
          CalendarMonthDef(name: '花信月', days: 30, seasonIndex: 0),
          CalendarMonthDef(name: '青阳月', days: 30, seasonIndex: 0),
          CalendarMonthDef(name: '初夏月', days: 30, seasonIndex: 1),
          CalendarMonthDef(name: '炽阳月', days: 30, seasonIndex: 1),
          CalendarMonthDef(name: '星澜月', days: 30, seasonIndex: 1),
          CalendarMonthDef(name: '白露月', days: 30, seasonIndex: 2),
          CalendarMonthDef(name: '收获月', days: 30, seasonIndex: 2),
          CalendarMonthDef(name: '霜降月', days: 30, seasonIndex: 2),
          CalendarMonthDef(name: '玄冬月', days: 30, seasonIndex: 3),
          CalendarMonthDef(name: '寒潮月', days: 30, seasonIndex: 3),
          CalendarMonthDef(name: '岁末月', days: 30, seasonIndex: 3),
        ];
    return CalendarConfig(
      usePureDayCounter: false,
      yearPrefix: yearPrefix,
      yearSuffix: yearSuffix,
      startYear: startYear,
      startMonth: startMonth.clamp(1, resolvedMonths.length),
      startDay: startDay,
      startWeekdayIndex: startWeekdayIndex,
      months: resolvedMonths,
      gregorianLeapYears: false,
      weekdays: weekdays,
      weekendIndices: weekendIndices,
      seasons: seasons,
      holidays: holidays,
      schedules: schedules,
      clock: clock,
      dateFormatter: dateFormatter,
      timeFormatter: timeFormatter,
    );
  }

  /// 计算指定年份是否为公历闰年。
  static bool isLeapYear(int year) {
    if (year % 400 == 0) return true;
    if (year % 100 == 0) return false;
    return year % 4 == 0;
  }

  static int _gregorianDaysInMonth(int year, int month) {
    const base = <int>[31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2 && isLeapYear(year)) return 29;
    return base[(month - 1).clamp(0, 11)];
  }

  /// 获取某年某月（1-based）的天数。
  int daysInMonth(int year, int month1Based) {
    if (months.isEmpty) return 30;
    final idx = (month1Based - 1).clamp(0, months.length - 1);
    if (gregorianLeapYears && month1Based == 2 && isLeapYear(year)) {
      return 29;
    }
    return months[idx].days;
  }

  /// 获取指定年份的总天数。
  int daysInYear(int year) {
    if (months.isEmpty) return 360;
    int total = 0;
    for (int m = 1; m <= months.length; m++) {
      total += daysInMonth(year, m);
    }
    return total;
  }
}

/// 纯函数历法推算引擎：将 `GameState` 的天/时段/分钟无状态映射为完整的 [CalendarSnapshot] 与跨周期事件报告。
class CalendarEngine {
  const CalendarEngine._();

  /// 根据累计天数 [totalDay]（1-based）推算结构化日历日期。
  static CalendarDate resolveDate(CalendarConfig config, int totalDay) {
    final safeTotalDay = totalDay < 1 ? 1 : totalDay;
    final offsetDays = safeTotalDay - 1;

    final hasWeekdays = config.weekdays.isNotEmpty;
    final weekLen = hasWeekdays ? config.weekdays.length : 7;
    final weekdayIndex = hasWeekdays
        ? (config.startWeekdayIndex + offsetDays) % weekLen
        : 0;
    final weekdayName = hasWeekdays ? config.weekdays[weekdayIndex] : '';
    final isWeekend =
        hasWeekdays && config.weekendIndices.contains(weekdayIndex);
    final weekNumber = hasWeekdays
        ? ((config.startWeekdayIndex + offsetDays) ~/ weekLen) + 1
        : (offsetDays ~/ 7) + 1;

    if (config.usePureDayCounter || config.months.isEmpty) {
      final hasSeasons = config.seasons.isNotEmpty;
      final seasonIdx = hasSeasons
          ? ((offsetDays ~/ 30) % config.seasons.length)
          : 0;
      return CalendarDate(
        totalDay: safeTotalDay,
        year: 1,
        month: 1,
        monthName: '',
        dayOfMonth: safeTotalDay,
        dayOfYear: safeTotalDay,
        weekdayIndex: weekdayIndex,
        weekdayName: weekdayName,
        isWeekend: isWeekend,
        weekNumber: weekNumber,
        seasonIndex: seasonIdx,
        seasonName: hasSeasons ? config.seasons[seasonIdx] : '',
      );
    }

    int year = config.startYear;
    int month = config.startMonth.clamp(1, config.months.length);
    int day = config.startDay.clamp(1, config.daysInMonth(year, month));
    int remaining = offsetDays;

    // 快速按整年跳过大跨度天数，保证长周目 O(年数) 极速推算
    while (remaining > 0) {
      final daysLeftInMonth = config.daysInMonth(year, month) - day;
      if (remaining <= daysLeftInMonth) {
        day += remaining;
        remaining = 0;
      } else {
        remaining -= (daysLeftInMonth + 1);
        day = 1;
        month += 1;
        if (month > config.months.length) {
          month = 1;
          year += 1;
          // 已回到年初 1 月 1 日，可直接按整年跃进
          while (remaining >= config.daysInYear(year)) {
            remaining -= config.daysInYear(year);
            year += 1;
          }
        }
      }
    }

    int dayOfYear = day;
    for (int m = 1; m < month; m++) {
      dayOfYear += config.daysInMonth(year, m);
    }

    final monthDef = config.months[month - 1];
    final hasSeasons = config.seasons.isNotEmpty;
    int seasonIdx = 0;
    if (hasSeasons) {
      if (monthDef.seasonIndex != null) {
        seasonIdx = monthDef.seasonIndex!.clamp(0, config.seasons.length - 1);
      } else {
        seasonIdx = (((month - 1) * config.seasons.length) ~/
                config.months.length)
            .clamp(0, config.seasons.length - 1);
      }
    }

    return CalendarDate(
      totalDay: safeTotalDay,
      year: year,
      month: month,
      monthName: monthDef.name,
      dayOfMonth: day,
      dayOfYear: dayOfYear,
      weekdayIndex: weekdayIndex,
      weekdayName: weekdayName,
      isWeekend: isWeekend,
      weekNumber: weekNumber,
      seasonIndex: seasonIdx,
      seasonName: hasSeasons ? config.seasons[seasonIdx] : '',
    );
  }

  /// 构建完整的 [CalendarSnapshot]（含日期、时钟、今日节日与所有日程倒计时）。
  static CalendarSnapshot snapshot({
    required CalendarConfig config,
    required int totalDay,
    required int timeSlot,
    required String timeSlotName,
    required int minuteOfDay,
    List<CalendarSchedule> runtimeSchedules = const <CalendarSchedule>[],
  }) {
    final date = resolveDate(config, totalDay);
    final clock = config.clock;
    final normalizedMin =
        ((minuteOfDay % clock.minutesPerDay) + clock.minutesPerDay) %
            clock.minutesPerDay;
    final hour = normalizedMin ~/ clock.minutesPerHour;
    final minute = normalizedMin % clock.minutesPerHour;
    final clockText = clock.formatClock(normalizedMin);

    final holidaysToday =
        config.holidays.where((h) => h.matches(date)).toList();

    // 合并静态日程与运行期动态日程（同 ID 时运行期状态优先）
    final mergedMap = <String, CalendarSchedule>{
      for (final s in config.schedules) s.id: s,
      for (final s in runtimeSchedules) s.id: s,
    };

    final scheduleStatuses = <CalendarScheduleStatus>[];
    for (final s in mergedMap.values) {
      final remaining = _daysUntilSchedule(config, date, s);
      if (remaining != null) {
        scheduleStatuses.add(
          CalendarScheduleStatus(schedule: s, daysRemaining: remaining),
        );
      }
    }
    scheduleStatuses.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));

    final dateLabel = config.dateFormatter?.call(date) ??
        _defaultDateLabel(config, date);

    final defaultTimeLabel =
        clock.enabled ? '$clockText $timeSlotName' : timeSlotName;

    final provisional = CalendarSnapshot(
      date: date,
      timeSlot: timeSlot,
      timeSlotName: timeSlotName,
      minuteOfDay: normalizedMin,
      clockEnabled: clock.enabled,
      hour: hour,
      minute: minute,
      clockText: clockText,
      dateLabel: dateLabel,
      timeLabel: defaultTimeLabel,
      fullLabel: '$dateLabel · $defaultTimeLabel',
      holidaysToday: List<CalendarHoliday>.unmodifiable(holidaysToday),
      schedules: List<CalendarScheduleStatus>.unmodifiable(scheduleStatuses),
    );

    if (config.timeFormatter == null) {
      return provisional;
    }

    final customTimeLabel = config.timeFormatter!(provisional);
    return CalendarSnapshot(
      date: date,
      timeSlot: timeSlot,
      timeSlotName: timeSlotName,
      minuteOfDay: normalizedMin,
      clockEnabled: clock.enabled,
      hour: hour,
      minute: minute,
      clockText: clockText,
      dateLabel: dateLabel,
      timeLabel: customTimeLabel,
      fullLabel: '$dateLabel · $customTimeLabel',
      holidaysToday: provisional.holidaysToday,
      schedules: provisional.schedules,
    );
  }

  /// 计算从 [currentTotalDay] 到目标历法月日（或指定年月日）的剩余天数。
  static int? daysUntilDate(
    CalendarConfig config,
    int currentTotalDay, {
    int? year,
    required int month,
    required int dayOfMonth,
  }) {
    if (config.usePureDayCounter || config.months.isEmpty) return null;
    final current = resolveDate(config, currentTotalDay);
    final safeMonth = month.clamp(1, config.months.length);

    if (year != null) {
      final targetTotal = _toAbsoluteDayIndex(config, year, safeMonth, dayOfMonth);
      final currentAbs =
          _toAbsoluteDayIndex(config, current.year, current.month, current.dayOfMonth);
      return targetTotal - currentAbs;
    }

    // 未指定年份：优先匹配当年，若已过则匹配下一年
    final currentAbs =
        _toAbsoluteDayIndex(config, current.year, current.month, current.dayOfMonth);
    var targetAbs =
        _toAbsoluteDayIndex(config, current.year, safeMonth, dayOfMonth);
    if (targetAbs < currentAbs) {
      targetAbs =
          _toAbsoluteDayIndex(config, current.year + 1, safeMonth, dayOfMonth);
    }
    return targetAbs - currentAbs;
  }

  /// 计算前后两次时间快照之间的跨周期变更（供引擎有序派发 `onDayChanged` / `onWeekChanged` / `onMonthChanged` / `onSeasonChanged` / `onYearChanged` / `onHoliday`）。
  static CalendarTransition computeTransition({
    required CalendarConfig config,
    required CalendarSnapshot before,
    required CalendarSnapshot after,
  }) {
    final daysElapsed = after.totalDay - before.totalDay;
    final dayChanged = daysElapsed > 0;
    final weekChanged =
        dayChanged && config.weekdays.isNotEmpty && after.weekNumber > before.weekNumber;
    final monthChanged = dayChanged &&
        !config.usePureDayCounter &&
        (after.year != before.year || after.month != before.month);
    final seasonChanged = dayChanged &&
        config.seasons.isNotEmpty &&
        (after.seasonIndex != before.seasonIndex ||
            (after.year != before.year && config.seasons.length == 1));
    final yearChanged =
        dayChanged && !config.usePureDayCounter && after.year > before.year;

    // 收集跨过期间命中的所有节日（通常跨 1 天即今日节日）
    final triggeredHolidays = <CalendarHoliday>[];
    if (dayChanged) {
      final seen = <String>{};
      final start = before.totalDay + 1;
      final end = after.totalDay;
      for (int d = start; d <= end; d++) {
        final date = resolveDate(config, d);
        for (final h in config.holidays) {
          if (h.matches(date) && seen.add(h.id)) {
            triggeredHolidays.add(h);
          }
        }
      }
    }

    return CalendarTransition(
      previous: before,
      current: after,
      daysElapsed: daysElapsed,
      dayChanged: dayChanged,
      weekChanged: weekChanged,
      monthChanged: monthChanged,
      seasonChanged: seasonChanged,
      yearChanged: yearChanged,
      triggeredHolidays: List<CalendarHoliday>.unmodifiable(triggeredHolidays),
    );
  }

  static String _defaultDateLabel(CalendarConfig config, CalendarDate date) {
    if (config.usePureDayCounter) {
      final wk = date.weekdayName.isNotEmpty ? ' ${date.weekdayName}' : '';
      return '第 ${date.totalDay} 天$wk';
    }
    final yearPart = '${config.yearPrefix}${date.year}${config.yearSuffix}';
    final datePart = '$yearPart ${date.monthName}${date.dayOfMonth}日';
    final wk = date.weekdayName.isNotEmpty ? ' ${date.weekdayName}' : '';
    return '$datePart$wk';
  }

  static int? _daysUntilSchedule(
    CalendarConfig config,
    CalendarDate current,
    CalendarSchedule schedule,
  ) {
    if (schedule.targetTotalDay != null) {
      return schedule.targetTotalDay! - current.totalDay;
    }
    if (schedule.targetMonth != null && schedule.targetDayOfMonth != null) {
      return daysUntilDate(
        config,
        current.totalDay,
        year: schedule.targetYear,
        month: schedule.targetMonth!,
        dayOfMonth: schedule.targetDayOfMonth!,
      );
    }
    return null;
  }

  static int _toAbsoluteDayIndex(
    CalendarConfig config,
    int year,
    int month,
    int day,
  ) {
    int days = 0;
    if (year >= config.startYear) {
      for (int y = config.startYear; y < year; y++) {
        days += config.daysInYear(y);
      }
    } else {
      for (int y = year; y < config.startYear; y++) {
        days -= config.daysInYear(y);
      }
    }
    final safeMonth = month.clamp(1, config.months.length);
    for (int m = 1; m < safeMonth; m++) {
      days += config.daysInMonth(year, m);
    }
    final safeDay = day.clamp(1, config.daysInMonth(year, safeMonth));
    return days + safeDay;
  }
}
