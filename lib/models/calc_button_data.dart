import 'package:graphing_calculator/models/button_mode.dart';
import 'package:graphing_calculator/models/calc_menu.dart';
import 'package:graphing_calculator/models/calc_menus.dart';
import 'package:graphing_calculator/models/calc_token.dart';
import 'package:graphing_calculator/models/calculator_buffer.dart';

import 'button_type.dart';

enum ButtonAction {
  digit0,
  digit1,
  digit2,
  digit3,
  digit4,
  digit5,
  digit6,
  digit7,
  digit8,
  digit9,

  add,
  subtract,
  multiply,
  divide,
  power,

  decimal,
  negative,

  sin,
  cos,
  tan,
  log,
  ln,

  leftParen,
  rightParen,

  comma,

  left,
  right,
  up,
  down,

  delete,
  enter,

  yEquals,
  window,
  zoom,
  trace,
  graph,

  math,
  apps,
  prgm,
  vars,
  clear,

  reciprocal,
  square,
  squareRoot,

  store,

  second,
  mode,
  alpha,
  xtheta,
  stat,

  on,

  asin,
  acos,
  atan,
  tenToX,
  eToX,
  statPlot,
  tblSet,
  format,
  calcMenu,
  table,
  quit,
  ins,
  link,
  fraction,
  list,
  test,
  angle,
  draw,
  distr,
  matrix,
  piConst,
  ee,
  leftBrace,
  rightBrace,
  leftBracket,
  rightBracket,
  eConst,
  rcl,
  mem,
  off,
  catalog,
  colon,
  quotation,
  space,
  questionMark,
  ans,
  entry,

  f1,
  f2,
  f3,
  f4,
  f5,
  letterA,
  letterB,
  letterC,
  letterD,
  letterE,
  letterF,
  letterG,
  letterH,
  letterI,
  letterJ,
  letterK,
  letterL,
  letterM,
  letterN,
  letterO,
  letterP,
  letterQ,
  letterR,
  letterS,
  letterT,
  letterU,
  letterV,
  letterW,
  letterX,
  letterY,
  letterZ,
  letteru,
  letterv,
  letterw,
  l1,
  l2,
  l3,
  l4,
  l5,
  l6,
  theta,
  imaginaryUnit,
  solve,
}

class CalcButtonFunction {
  final String label;
  final ButtonType type;
  final ButtonAction action;

  const CalcButtonFunction(this.label, this.type, this.action);
}

class CalcButtonData {
  final String label;
  final ButtonType type;
  final ButtonAction action;

  final CalcButtonFunction? secondFunction;

  final CalcButtonFunction? alphaFunction;

  const CalcButtonData(
    this.label,
    this.type,
    this.action, {
    this.secondFunction,
    this.alphaFunction,
  });

  CalcButtonFunction resolve(ButtonMode mode) {
    if (mode.isAlpha && alphaFunction != null) return alphaFunction!;
    if (mode.isSecond && secondFunction != null) return secondFunction!;
    return CalcButtonFunction(label, type, action);
  }
}

extension ButtonActionExecutor on ButtonAction {
  void execute(CalculatorBuffer buffer) {
    if (this == ButtonAction.second) {
      _advanceSecond(buffer);
      return;
    }
    if (this == ButtonAction.alpha) {
      _advanceAlpha(buffer);
      return;
    }

    if (this == ButtonAction.quit) {
      buffer.quitToHome();
      _consumeShift(buffer);
      return;
    }

    if (buffer.hasMenu) {
      final menu = buffer.activeMenu;
      if (menu is CalcMenu && menu.allowSwitch && _opensMenuOrScreen) {
        buffer.popMenu();
      } else {
        _sendToMenu(buffer);
        _consumeShift(buffer);
        return;
      }
    }

    if (buffer.isGraph &&
        !_isScreenKey &&
        this != ButtonAction.zoom &&
        this != ButtonAction.calcMenu) {
      if (_handleGraphKey(buffer)) {
        _consumeShift(buffer);
        return;
      }
      buffer.closeGraph();
    }

    switch (this) {
      case ButtonAction.left:
        buffer.moveLeft();
        break;
      case ButtonAction.right:
        buffer.moveRight();
        break;
      case ButtonAction.up:
        buffer.moveUp();
        break;
      case ButtonAction.down:
        buffer.moveDown();
        break;

      case ButtonAction.clear:
        buffer.clear();
        break;
      case ButtonAction.delete:
        buffer.delete();
        break;
      case ButtonAction.ins:
        buffer.toggleOverwriteMode();
        break;
      case ButtonAction.enter:
        buffer.enter();
        break;

      case ButtonAction.digit0:
        buffer.insertDigit("0");
        break;
      case ButtonAction.digit1:
        buffer.insertDigit("1");
        break;
      case ButtonAction.digit2:
        buffer.insertDigit("2");
        break;
      case ButtonAction.digit3:
        buffer.insertDigit("3");
        break;
      case ButtonAction.digit4:
        buffer.insertDigit("4");
        break;
      case ButtonAction.digit5:
        buffer.insertDigit("5");
        break;
      case ButtonAction.digit6:
        buffer.insertDigit("6");
        break;
      case ButtonAction.digit7:
        buffer.insertDigit("7");
        break;
      case ButtonAction.digit8:
        buffer.insertDigit("8");
        break;
      case ButtonAction.digit9:
        buffer.insertDigit("9");
        break;

      case ButtonAction.decimal:
        buffer.insertDigit(".");
        break;
      case ButtonAction.negative:
        buffer.insertNegate();
        break;

      case ButtonAction.add:
        buffer.insertOperator(OperatorType.add);
        break;
      case ButtonAction.subtract:
        buffer.insertOperator(OperatorType.subtract);
        break;
      case ButtonAction.multiply:
        buffer.insertOperator(OperatorType.multiply);
        break;
      case ButtonAction.divide:
        buffer.insertOperator(OperatorType.divide);
        break;
      case ButtonAction.power:
        buffer.insertExponent();
        break;

      case ButtonAction.sin:
        buffer.insertToken(FunctionToken(FunctionType.sin));
        break;
      case ButtonAction.cos:
        buffer.insertToken(FunctionToken(FunctionType.cos));
        break;
      case ButtonAction.tan:
        buffer.insertToken(FunctionToken(FunctionType.tan));
        break;
      case ButtonAction.log:
        buffer.insertToken(FunctionToken(FunctionType.log));
        break;
      case ButtonAction.ln:
        buffer.insertToken(FunctionToken(FunctionType.ln));
        break;

      case ButtonAction.asin:
        buffer.insertToken(FunctionToken(FunctionType.asin));
        break;
      case ButtonAction.acos:
        buffer.insertToken(FunctionToken(FunctionType.acos));
        break;
      case ButtonAction.atan:
        buffer.insertToken(FunctionToken(FunctionType.atan));
        break;

      case ButtonAction.squareRoot:
        buffer.insertRoot();
        break;

      case ButtonAction.leftParen:
        buffer.insertToken(LeftParenToken());
        break;
      case ButtonAction.rightParen:
        buffer.insertToken(RightParenToken());
        break;

      case ButtonAction.square:
        buffer.insertSquare();
        break;

      case ButtonAction.reciprocal:
        buffer.insertReciprocal();
        break;

      case ButtonAction.tenToX:
        buffer.insertPowerOfTen();
        break;

      case ButtonAction.eToX:
        buffer.insertPowerOfE();
        break;

      case ButtonAction.f1:
        buffer.pushMenu(CalcMenus.frac(buffer));
        break;

      case ButtonAction.piConst:
        buffer.insertConstant(ConstantType.pi);
        break;
      case ButtonAction.eConst:
        buffer.insertConstant(ConstantType.eulers);
        break;

      case ButtonAction.store:
        buffer.insertStore();
        break;

      case ButtonAction.ans:
        buffer.insertAns();
        break;

      case ButtonAction.letterA:
      case ButtonAction.letterB:
      case ButtonAction.letterC:
      case ButtonAction.letterD:
      case ButtonAction.letterE:
      case ButtonAction.letterF:
      case ButtonAction.letterG:
      case ButtonAction.letterH:
      case ButtonAction.letterI:
      case ButtonAction.letterJ:
      case ButtonAction.letterK:
      case ButtonAction.letterL:
      case ButtonAction.letterM:
      case ButtonAction.letterN:
      case ButtonAction.letterO:
      case ButtonAction.letterP:
      case ButtonAction.letterQ:
      case ButtonAction.letterR:
      case ButtonAction.letterS:
      case ButtonAction.letterT:
      case ButtonAction.letterU:
      case ButtonAction.letterV:
      case ButtonAction.letterW:
      case ButtonAction.letterX:
      case ButtonAction.letterY:
      case ButtonAction.letterZ:
        buffer.insertVariable(name.substring('letter'.length).toUpperCase());
        break;
      case ButtonAction.theta:
        buffer.insertVariable('θ');
        break;

      case ButtonAction.math:
        buffer.pushMenu(CalcMenus.math(buffer));
        break;

      case ButtonAction.yEquals:
        buffer.openYEquals();
        break;

      case ButtonAction.window:
        buffer.openWindow();
        break;

      case ButtonAction.graph:
        buffer.openGraph();
        break;

      case ButtonAction.xtheta:
        buffer.insertVariable('X');
        break;

      case ButtonAction.fraction:
        buffer.insertFraction();
        break;

      case ButtonAction.comma:
        buffer.insertToken(CommaToken());
        break;

      case ButtonAction.zoom:
        buffer.pushMenu(CalcMenus.zoom(buffer));
        break;

      case ButtonAction.test:
        buffer.pushMenu(CalcMenus.test(buffer));
        break;

      case ButtonAction.calcMenu:
        buffer.pushMenu(CalcMenus.calc(buffer));
        break;

      case ButtonAction.vars:
      case ButtonAction.trace:
      case ButtonAction.apps:
      case ButtonAction.prgm:
      case ButtonAction.mode:
      case ButtonAction.stat:
      case ButtonAction.on:
      case ButtonAction.statPlot:
      case ButtonAction.tblSet:
      case ButtonAction.format:
      case ButtonAction.table:
      case ButtonAction.quit:
      case ButtonAction.link:
      case ButtonAction.list:
      case ButtonAction.angle:
      case ButtonAction.draw:
      case ButtonAction.distr:
      case ButtonAction.matrix:
      case ButtonAction.ee:
      case ButtonAction.leftBrace:
      case ButtonAction.rightBrace:
      case ButtonAction.leftBracket:
      case ButtonAction.rightBracket:
      case ButtonAction.rcl:
      case ButtonAction.mem:
      case ButtonAction.off:
      case ButtonAction.catalog:
      case ButtonAction.colon:
      case ButtonAction.quotation:
      case ButtonAction.space:
      case ButtonAction.questionMark:
      case ButtonAction.entry:
      case ButtonAction.f2:
      case ButtonAction.f3:
      case ButtonAction.f4:
      case ButtonAction.f5:
      case ButtonAction.letteru:
      case ButtonAction.letterv:
      case ButtonAction.letterw:
      case ButtonAction.l1:
      case ButtonAction.l2:
      case ButtonAction.l3:
      case ButtonAction.l4:
      case ButtonAction.l5:
      case ButtonAction.l6:
      case ButtonAction.imaginaryUnit:
      case ButtonAction.solve:
        // TODO
        break;

      case ButtonAction.second:
      case ButtonAction.alpha:
        // Handled above before this switch is reached.
        break;
    }

    _consumeShift(buffer);
  }
}

extension _MenuRouting on ButtonAction {
  bool get _opensMenuOrScreen =>
      _isScreenKey ||
      this == ButtonAction.zoom ||
      this == ButtonAction.math ||
      this == ButtonAction.test ||
      this == ButtonAction.calcMenu ||
      this == ButtonAction.f1;

  bool _handleGraphKey(CalculatorBuffer buffer) {
    switch (this) {
      case ButtonAction.left:
        buffer.moveGraphCursor(-1, 0);
        return true;
      case ButtonAction.right:
        buffer.moveGraphCursor(1, 0);
        return true;
      case ButtonAction.up:
        buffer.moveGraphCursor(0, -1);
        return true;
      case ButtonAction.down:
        buffer.moveGraphCursor(0, 1);
        return true;
      case ButtonAction.clear:
        buffer.hideGraphCursor();
        return true;
      default:
        return false;
    }
  }

  bool get _isScreenKey =>
      this == ButtonAction.yEquals ||
      this == ButtonAction.window ||
      this == ButtonAction.graph;

  void _sendToMenu(CalculatorBuffer buffer) {
    final key = _menuKey;
    if (key != null) {
      buffer.handleMenuKey(key);
      return;
    }

    final selector = _menuSelector;
    if (selector != null) {
      buffer.handleMenuKey(MenuKey.selector, selector: selector);
    }
  }

  MenuKey? get _menuKey {
    switch (this) {
      case ButtonAction.up:
        return MenuKey.up;
      case ButtonAction.down:
        return MenuKey.down;
      case ButtonAction.left:
        return MenuKey.left;
      case ButtonAction.right:
        return MenuKey.right;
      case ButtonAction.enter:
        return MenuKey.enter;
      case ButtonAction.clear:
        return MenuKey.cancel;
      default:
        return null;
    }
  }

  String? get _menuSelector {
    final label = name;

    if (label.startsWith('digit')) {
      return label.substring('digit'.length);
    }
    if (label.startsWith('letter') && label.length == 'letter'.length + 1) {
      return label.substring('letter'.length).toUpperCase();
    }

    return null;
  }
}

void _advanceSecond(CalculatorBuffer buffer) {
  switch (buffer.mode) {
    case ButtonMode.normal:
      buffer.setMode(ButtonMode.second);
      break;
    case ButtonMode.second:
      buffer.setMode(ButtonMode.normal);
      break;
    case ButtonMode.alpha:
    case ButtonMode.alphaLock:
      buffer.setMode(ButtonMode.second);
      break;
  }
}

void _advanceAlpha(CalculatorBuffer buffer) {
  switch (buffer.mode) {
    case ButtonMode.normal:
      buffer.setMode(ButtonMode.alpha);
      break;
    case ButtonMode.second:
      buffer.setMode(ButtonMode.alphaLock);
      break;
    case ButtonMode.alpha:
    case ButtonMode.alphaLock:
      buffer.setMode(ButtonMode.normal);
      break;
  }
}

void _consumeShift(CalculatorBuffer buffer) {
  switch (buffer.mode) {
    case ButtonMode.second:
      buffer.setMode(ButtonMode.normal);
      break;
    case ButtonMode.alpha:
      buffer.setMode(ButtonMode.normal);
      break;
    case ButtonMode.alphaLock:
      break;
    case ButtonMode.normal:
      break;
  }
}
