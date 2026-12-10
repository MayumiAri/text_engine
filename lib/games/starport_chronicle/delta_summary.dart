import '../../core/era_core.dart';

/// 统一格式的收益/变动提示组件
class DeltaSummary extends StatelessEraNode {
  final List<String> entries;
  final EngineColor color;

  const DeltaSummary(this.entries, {this.color = EngineColor.emerald});

  @override
  EraNode build(EraContext ctx) => Narrate(
        '变动：${entries.join(' · ')}',
        color: color,
      );
}
