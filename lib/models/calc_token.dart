import 'dart:math' as math;

abstract class CalcToken {
  String get displayText;

  int get cursorLength => displayText.length;
}

abstract class BoxToken extends CalcToken {
  final List<CalcToken> children;

  BoxToken(this.children);

  @override
  int get cursorLength => 1;

  List<List<CalcToken>> get parts => [children];

  int? verticalNeighbor(int part, {required bool up}) => null;
}

String _joinTokens(List<CalcToken> tokens) =>
    tokens.map((t) => t.displayText).join();

class ExponentToken extends BoxToken {
  ExponentToken([List<CalcToken>? children]) : super(children ?? []);

  @override
  String get displayText => '^(${children.map((t) => t.displayText).join()})';
}

class RootToken extends BoxToken {
  RootToken([List<CalcToken>? children]) : super(children ?? []);

  @override
  String get displayText => '√(${children.map((t) => t.displayText).join()})';
}

class FractionToken extends BoxToken {
  final List<CalcToken> denominator;

  FractionToken([List<CalcToken>? numerator, List<CalcToken>? denominator])
    : denominator = denominator ?? [],
      super(numerator ?? []);

  List<CalcToken> get numerator => children;

  @override
  List<List<CalcToken>> get parts => [children, denominator];

  @override
  int? verticalNeighbor(int part, {required bool up}) {
    if (up && part == 1) return 0;
    if (!up && part == 0) return 1;
    return null;
  }

  @override
  String get displayText =>
      '(${children.map((t) => t.displayText).join()})÷'
      '(${denominator.map((t) => t.displayText).join()})';
}

class AbsToken extends BoxToken {
  AbsToken([List<CalcToken>? children]) : super(children ?? []);

  @override
  String get displayText => 'abs(${_joinTokens(children)})';
}

class NthRootToken extends BoxToken {
  final List<CalcToken> radicand;

  NthRootToken([List<CalcToken>? index, List<CalcToken>? radicand])
    : radicand = radicand ?? [],
      super(index ?? []);

  List<CalcToken> get index => children;

  @override
  List<List<CalcToken>> get parts => [children, radicand];

  @override
  int? verticalNeighbor(int part, {required bool up}) {
    if (up && part == 1) return 0;
    if (!up && part == 0) return 1;
    return null;
  }

  @override
  String get displayText =>
      '(${_joinTokens(children)})ˣ√(${_joinTokens(radicand)})';
}

class LogBaseToken extends BoxToken {
  final List<CalcToken> value;

  LogBaseToken([List<CalcToken>? base, List<CalcToken>? value])
    : value = value ?? [],
      super(base ?? []);

  List<CalcToken> get base => children;

  @override
  List<List<CalcToken>> get parts => [children, value];

  @override
  int? verticalNeighbor(int part, {required bool up}) {
    if (up && part == 0) return 1;
    if (!up && part == 1) return 0;
    return null;
  }

  @override
  String get displayText =>
      'logBASE(${_joinTokens(value)},${_joinTokens(children)})';
}

class SigmaToken extends BoxToken {
  final List<CalcToken> upper;
  final List<CalcToken> body;

  SigmaToken([
    List<CalcToken>? lower,
    List<CalcToken>? upper,
    List<CalcToken>? body,
  ]) : upper = upper ?? [],
       body = body ?? [],
       super(lower ?? []);

  List<CalcToken> get lower => children;

  @override
  List<List<CalcToken>> get parts => [children, upper, body];

  @override
  int? verticalNeighbor(int part, {required bool up}) {
    if (up && part != 1) return 1;
    if (!up && part != 0) return 0;
    return null;
  }

  @override
  String get displayText =>
      'Σ(${_joinTokens(body)},X,${_joinTokens(children)},${_joinTokens(upper)})';
}

class MixedFractionToken extends BoxToken {
  final List<CalcToken> numerator;
  final List<CalcToken> denominator;

  MixedFractionToken([
    List<CalcToken>? whole,
    List<CalcToken>? numerator,
    List<CalcToken>? denominator,
  ]) : numerator = numerator ?? [],
       denominator = denominator ?? [],
       super(whole ?? []);

  List<CalcToken> get whole => children;

  @override
  List<List<CalcToken>> get parts => [children, numerator, denominator];

  @override
  int? verticalNeighbor(int part, {required bool up}) {
    if (up && part == 2) return 1;
    if (!up && part == 1) return 2;
    return null;
  }

  @override
  String get displayText =>
      '(${_joinTokens(children)}+(${_joinTokens(numerator)})÷'
      '(${_joinTokens(denominator)}))';
}

class NumberToken extends CalcToken {
  final String value;

  NumberToken(this.value);

  @override
  String get displayText => value;
}

enum ConstantType { pi, eulers, ten }

class ConstantToken extends CalcToken {
  final ConstantType type;

  ConstantToken(this.type);

  double get value {
    switch (type) {
      case ConstantType.pi:
        return math.pi;
      case ConstantType.eulers:
        return math.e;
      case ConstantType.ten:
        return 10;
    }
  }

  @override
  String get displayText {
    switch (type) {
      case ConstantType.pi:
        return 'π';
      case ConstantType.eulers:
        return 'e';
      case ConstantType.ten:
        return '10';
    }
  }

  @override
  int get cursorLength => 1;
}

class VariableToken extends CalcToken {
  final String name;

  VariableToken(this.name);

  @override
  String get displayText => name;

  @override
  int get cursorLength => 1;
}

class AnsToken extends CalcToken {
  @override
  String get displayText => 'Ans';

  @override
  int get cursorLength => 1;
}

class StoreToken extends CalcToken {
  @override
  String get displayText => '→';

  @override
  int get cursorLength => 1;
}

// might be renamed when other things are included
class NegateToken extends CalcToken {
  @override
  String get displayText => '-';

  @override
  int get cursorLength => 1;
}

class CommaToken extends CalcToken {
  @override
  String get displayText => ',';

  @override
  int get cursorLength => 1;
}

enum OperatorType { add, subtract, multiply, divide, power }

class OperatorToken extends CalcToken {
  final OperatorType type;

  OperatorToken(this.type);

  @override
  String get displayText {
    switch (type) {
      case OperatorType.add:
        return '+';
      case OperatorType.subtract:
        return '―';
      case OperatorType.multiply:
        return 'X';
      case OperatorType.divide:
        return '÷';
      case OperatorType.power:
        return '^';
    }
  }
}

enum FunctionType {
  sin,
  cos,
  tan,
  log,
  ln,
  asin,
  acos,
  atan,
  squareRoot,
  round,
  iPart,
  fPart,
  intFloor,
  min,
  max,
  lcm,
  gcd,
}

class FunctionToken extends CalcToken {
  final FunctionType type;

  FunctionToken(this.type);

  @override
  String get displayText {
    switch (type) {
      case FunctionType.sin:
        return 'sin(';
      case FunctionType.cos:
        return 'cos(';
      case FunctionType.tan:
        return 'tan(';
      case FunctionType.log:
        return 'log(';
      case FunctionType.ln:
        return 'ln(';
      case FunctionType.asin:
        return 'sin⁻¹(';
      case FunctionType.acos:
        return 'cos⁻¹(';
      case FunctionType.atan:
        return 'tan⁻¹(';
      case FunctionType.squareRoot:
        return '√(';
      case FunctionType.round:
        return 'round(';
      case FunctionType.iPart:
        return 'iPart(';
      case FunctionType.fPart:
        return 'fPart(';
      case FunctionType.intFloor:
        return 'int(';
      case FunctionType.min:
        return 'min(';
      case FunctionType.max:
        return 'max(';
      case FunctionType.lcm:
        return 'lcm(';
      case FunctionType.gcd:
        return 'gcd(';
    }
  }
}

class LeftParenToken extends CalcToken {
  @override
  String get displayText => '(';
}

class RightParenToken extends CalcToken {
  @override
  String get displayText => ')';
}
