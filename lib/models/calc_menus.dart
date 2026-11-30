import 'package:graphing_calculator/models/calc_dialog.dart';
import 'package:graphing_calculator/models/calc_error.dart';
import 'package:graphing_calculator/models/calc_menu.dart';
import 'package:graphing_calculator/models/calc_token.dart';
import 'package:graphing_calculator/models/calculator_buffer.dart';
import 'package:graphing_calculator/models/graph_function.dart';

class CalcMenus {
  static CalcDialog graphStyle(CalculatorBuffer buffer, int functionIndex) {
    final fn = buffer.functions[functionIndex];

    final color = DialogField(
      'Color:',
      [for (final c in GraphColor.values) c.label],
      selected: fn.color.index,
      optionColors: [for (final c in GraphColor.values) c.color],
    );

    final line = DialogField('Line:', [
      for (final s in GraphLineStyle.values) s.glyph,
    ], selected: fn.lineStyle.index);

    return CalcDialog(
      fields: [color, line],
      buttons: const ['OK', 'CLEAR'],
      onButton: (dialog, button) {
        if (button == 0) {
          fn.color = GraphColor.values[color.selected];
          fn.lineStyle = GraphLineStyle.values[line.selected];
          buffer.popMenu();
        } else {
          color.selected = GraphColor.defaultFor(functionIndex).index;
          line.selected = GraphLineStyle.normal.index;
        }
      },
      onCancel: (_) => buffer.popMenu(),
    );
  }

  static CalcMenu zoom(CalculatorBuffer buffer) {
    return CalcMenu(
      allowSwitch: true,
      pages: const [
        MenuPage('ZOOM', [
          MenuItem('ZBox'),
          MenuItem('Zoom In'),
          MenuItem('Zoom Out'),
          MenuItem('ZDecimal'),
          MenuItem('ZSquare'),
          MenuItem('ZStandard'),
          MenuItem('ZTrig'),
          MenuItem('ZInteger'),
          MenuItem('ZoomStat'),
          MenuItem('ZoomFit'),
          MenuItem('ZQuadrant1'),
          MenuItem('ZFrac1/2'),
          MenuItem('ZFrac1/3'),
          MenuItem('ZFrac1/4'),
          MenuItem('ZFrac1/5'),
          MenuItem('ZFrac1/8'),
          MenuItem('ZFrac1/10'),
        ]),
        MenuPage('MEMORY', [
          MenuItem('ZPrevious'),
          MenuItem('ZoomSto'),
          MenuItem('ZoomRcl'),
          MenuItem('SetFactors...'),
        ]),
      ],
      // TODO commands do nothing
      onSelect: (menu, pageIndex, itemIndex) => buffer.popMenu(),
      onCancel: (_) => buffer.popMenu(),
    );
  }

  static CalcMenu test(CalculatorBuffer buffer) {
    return CalcMenu(
      allowSwitch: true,
      pages: const [
        MenuPage('TEST', [
          MenuItem('='),
          MenuItem('≠'),
          MenuItem('>'),
          MenuItem('≥'),
          MenuItem('<'),
          MenuItem('≤'),
        ]),
        MenuPage('LOGIC', [
          MenuItem('and'),
          MenuItem('or'),
          MenuItem('xor'),
          MenuItem('not('),
        ]),
      ],
      // TODO commands do nothing
      onSelect: (menu, pageIndex, itemIndex) => buffer.popMenu(),
      onCancel: (_) => buffer.popMenu(),
    );
  }

  static CalcMenu calc(CalculatorBuffer buffer) {
    return CalcMenu(
      allowSwitch: true,
      heading: 'CALCULATE',
      pages: const [
        MenuPage('CALCULATE', [
          MenuItem('value'),
          MenuItem('zero'),
          MenuItem('minimum'),
          MenuItem('maximum'),
          MenuItem('intersect'),
          MenuItem('dy/dx'),
          MenuItem('∫f(x)dx'),
        ]),
      ],
      // TODO commands do nothing
      onSelect: (menu, pageIndex, itemIndex) => buffer.popMenu(),
      onCancel: (_) => buffer.popMenu(),
    );
  }

  static CalcMenu frac(CalculatorBuffer buffer) {
    return CalcMenu(
      allowSwitch: true,
      pages: const [
        MenuPage('FRAC', [
          MenuItem('n/d'),
          MenuItem('Un/d'),
          MenuItem('▶F◀▶D', enabled: false),
          MenuItem('▶n/d◀▶Un/d', enabled: false),
        ]),
      ],
      onSelect: (menu, _, itemIndex) {
        buffer.popMenu();
        if (itemIndex == 0) {
          buffer.insertFraction();
        } else if (itemIndex == 1) {
          buffer.insertMixedFraction();
        }
      },
      onCancel: (_) => buffer.popMenu(),
    );
  }

  static CalcMenu math(CalculatorBuffer buffer) {
    return CalcMenu(
      allowSwitch: true,
      pages: const [
        MenuPage('MATH', [
          MenuItem('▶Frac', enabled: false),
          MenuItem('▶Dec', enabled: false),
          MenuItem('³', enabled: false),
          MenuItem('³√(', enabled: false),
          MenuItem('ˣ√'),
          MenuItem('fMin(', enabled: false),
          MenuItem('fMax(', enabled: false),
          MenuItem('nDeriv('),
          MenuItem('fnInt('),
          MenuItem('summation Σ('),
          MenuItem('logBASE('),
        ]),
        MenuPage('NUM', [
          MenuItem('abs('),
          MenuItem('round('),
          MenuItem('iPart('),
          MenuItem('fPart('),
          MenuItem('int('),
          MenuItem('min('),
          MenuItem('max('),
          MenuItem('lcm('),
          MenuItem('gcd('),
        ]),
        MenuPage('CMPLX', [
          MenuItem('conj(', enabled: false),
          MenuItem('real(', enabled: false),
          MenuItem('imag(', enabled: false),
          MenuItem('angle(', enabled: false),
          MenuItem('abs(', enabled: false),
        ]),
        MenuPage('PROB', [
          MenuItem('rand', enabled: false),
          MenuItem('nPr', enabled: false),
          MenuItem('nCr', enabled: false),
          MenuItem('!', enabled: false),
          MenuItem('randInt(', enabled: false),
        ]),
      ],
      onSelect: (menu, pageIndex, itemIndex) {
        buffer.popMenu();

        final type = _mathFunctions['$pageIndex:$itemIndex'];
        if (type != null) {
          buffer.insertToken(FunctionToken(type));
          return;
        }

        switch ('$pageIndex:$itemIndex') {
          case '0:4':
            buffer.insertNthRoot();
            break;
          case '0:7':
            buffer.showError(NotImplementedYetError('nDeriv('));
            break;
          case '0:8':
            buffer.showError(NotImplementedYetError('fnInt('));
            break;
          case '0:9':
            buffer.insertSigma();
            break;
          case '0:10':
            buffer.insertLogBase();
            break;
          case '1:0':
            buffer.insertAbs();
            break;
        }
      },
      onCancel: (_) => buffer.popMenu(),
    );
  }

  // Maybe change
  static const Map<String, FunctionType> _mathFunctions = {
    '1:1': FunctionType.round,
    '1:2': FunctionType.iPart,
    '1:3': FunctionType.fPart,
    '1:4': FunctionType.intFloor,
    '1:5': FunctionType.min,
    '1:6': FunctionType.max,
    '1:7': FunctionType.lcm,
    '1:8': FunctionType.gcd,
  };
}
