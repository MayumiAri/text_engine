import '../../../core/era_core.dart';

/// 《星港纪事》角色文件的装配接口。只有人物 ID 与模板工厂是必需的。
class CharacterContent {
  final String id;
  final Character Function(String id) create;
  final EraNodeBuilder? greeting;
  final void Function(EngineRegistry reg)? registerContent;

  const CharacterContent({
    required this.id,
    required this.create,
    this.greeting,
    this.registerContent,
  });
}
