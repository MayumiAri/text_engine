/// 前端可以据此选择键盘类型，解析规则由请求本身决定。
enum InputKind { text, integer }

enum InputEnd { submitted, defaulted, timedOut, cancelled }

class InputResponse<T extends Object> {
  final InputEnd end;
  final T? value;

  const InputResponse(this.end, this.value);
}

/// 声明一次输入，只要解析或校验失败就继续等待同一次请求。
class InputRequest<T extends Object> {
  final String prompt;
  final InputKind kind;
  final T? Function(String raw) parse;
  final String? Function(T value)? validate;
  final String invalidMessage;
  final T? defaultValue;
  final Duration? timeout;
  final bool allowCancel;

  const InputRequest({
    required this.prompt,
    required this.parse,
    this.kind = InputKind.text,
    this.validate,
    this.invalidMessage = '输入无效，请重试。',
    this.defaultValue,
    this.timeout,
    this.allowCancel = false,
  });

  static InputRequest<String> text({
    required String prompt,
    String? Function(String value)? validate,
    String? defaultValue,
    Duration? timeout,
    bool allowCancel = false,
  }) =>
      InputRequest(
        prompt: prompt,
        parse: (raw) => raw.trim().isEmpty ? null : raw,
        validate: validate,
        invalidMessage: '请输入文字。',
        defaultValue: defaultValue,
        timeout: timeout,
        allowCancel: allowCancel,
      );

  static InputRequest<int> integer({
    required String prompt,
    String? Function(int value)? validate,
    int? defaultValue,
    Duration? timeout,
    bool allowCancel = false,
  }) =>
      InputRequest(
        prompt: prompt,
        kind: InputKind.integer,
        parse: (raw) => int.tryParse(raw.trim(), radix: 10),
        validate: validate,
        invalidMessage: '请输入十进制整数。',
        defaultValue: defaultValue,
        timeout: timeout,
        allowCancel: allowCancel,
      );
}

typedef InputReader = Future<InputResponse<T>> Function<T extends Object>(
  InputRequest<T> request,
);

/// 当前请求的显示数据。对象身份用于隔离旧输入框和取消按钮。
class InputPrompt {
  final String text;
  final InputKind kind;
  final String? defaultLabel;
  final Duration? timeout;
  final bool allowCancel;

  InputPrompt(InputRequest<Object> request)
      : text = request.prompt,
        kind = request.kind,
        defaultLabel = request.defaultValue?.toString(),
        timeout = request.timeout,
        allowCancel = request.allowCancel;
}
