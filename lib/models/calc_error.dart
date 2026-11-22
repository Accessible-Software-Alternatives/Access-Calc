abstract class CalcError implements Exception {
  final int tokenIndex;
  CalcError(this.tokenIndex);

  String get title;
  String get message;

  bool get canGoto => true;
}

class DivideByZeroError extends CalcError {
  DivideByZeroError(super.tokenIndex);

  @override
  String get title => 'DIVIDE BY 0';
  @override
  String get message =>
      'Attempted calculation contains division by 0.\nCalculation fails.';
}

class SyntaxError extends CalcError {
  SyntaxError(super.tokenIndex);

  @override
  String get title => 'SYNTAX';
  @override
  String get message =>
      'Check all arguments entered.\nPress + on menu item for Catalog Help.';
}

class ArgumentError extends CalcError {
  ArgumentError(super.tokenIndex);

  @override
  String get title => 'ARGUMENT';
  @override
  String get message =>
      'Check the type and number of arguments.\nPress + on menu item for catalog help.'; // TODO
}

class NotImplementedYetError extends CalcError {
  final String feature;

  NotImplementedYetError(this.feature) : super(0);

  @override
  String get title => 'NOT IMPLEMENTED';
  @override
  String get message => '$feature is not implemented yet.';

  @override
  bool get canGoto => false;
}

class NonrealAnswersError extends CalcError {
  NonrealAnswersError(super.tokenIndex);

  @override
  String get title => 'NONREAL ANSWERS';
  @override
  String get message =>
      'In REAL MODE, all calculations must result in a real number.';
}

class OverflowError extends CalcError {
  OverflowError(super.tokenIndex);

  @override
  String get title => 'OVERFLOW';
  @override
  String get message =>
      'Calculation exceeds the range of values that this machine can display.';
}

class WindowRangeError extends CalcError {
  WindowRangeError() : super(0);

  @override
  String get title => 'WINDOW RANGE';
  @override
  String get message => 'Xmin must be less than Xmax, and Ymin less than Ymax.';
  @override
  bool get canGoto => false;
}
