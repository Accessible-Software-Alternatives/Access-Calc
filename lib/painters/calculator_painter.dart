import 'package:flutter/material.dart';
import 'package:graphing_calculator/models/button_mode.dart';
import 'package:graphing_calculator/models/calc_dialog.dart';
import 'package:graphing_calculator/models/calc_menu.dart';
import 'package:graphing_calculator/models/calc_token.dart';
import 'package:graphing_calculator/models/calculator_buffer.dart';
import 'package:graphing_calculator/models/expression_layout.dart';
import 'package:graphing_calculator/models/graph_function.dart';
import 'package:graphing_calculator/models/graph_window.dart';
import 'package:graphing_calculator/painters/graph_painter.dart';
import 'package:graphing_calculator/painters/menu_painter.dart';

class CalculatorPainter extends CustomPainter {
  final CalculatorBuffer buffer;

  CalculatorPainter({required this.buffer});

  static const int columns = CalculatorBuffer.displayColumns;

  static const double _rowsOnScreen = 7;

  static const Color _highlightTextColor = Color(0xFFD8E0C8);

  @override
  void paint(Canvas canvas, Size size) {
    final menuRowHeight = size.height / CalculatorBuffer.visibleLineCount;

    final menuTextStyle = TextStyle(
      fontFamily: 'Courier',
      fontSize: menuRowHeight * 0.75,
      color: Colors.black,
      fontWeight: FontWeight.w600,
      height: 1,
    );

    final menu = buffer.activeMenu;

    if (menu is CalcMenu) {
      MenuPainter.paint(
        canvas: canvas,
        size: size,
        menu: menu,
        textStyle: menuTextStyle,
        columns: columns,
        visibleRows: CalculatorBuffer.visibleLineCount,
      );
      return;
    }

    switch (buffer.screen) {
      case CalcScreen.home:
        _paintHome(canvas, size);
        break;
      case CalcScreen.yEquals:
        _paintYEquals(canvas, size);
        break;
      case CalcScreen.window:
        _paintWindow(canvas, size);
        break;
      case CalcScreen.graph:
        GraphPainter.paint(
          canvas: canvas,
          size: size,
          window: buffer.window,
          functions: buffer.functions,
          variables: buffer.variables,
          generation: buffer.graphGeneration,
          reveal: buffer.graphReveal,
        );
        if (buffer.graphCursorActive) {
          _paintGraphCursor(canvas, size, menuTextStyle);
        }
        break;
    }

    if (menu is CalcDialog) {
      MenuPainter.paintDialog(
        canvas: canvas,
        size: size,
        dialog: menu,
        textStyle: menuTextStyle,
        columns: columns,
        visibleRows: CalculatorBuffer.visibleLineCount,
      );
    }
  }

  static const int _coordFieldChars = 13;

  static String _coordText(double value) {
    for (int precision = 10; precision >= 1; precision--) {
      var text = value.toStringAsPrecision(precision);
      if (text.contains('e')) {
        text = formatWindowValue(value);
      } else if (text.contains('.')) {
        text = text
            .replaceAll(RegExp(r'0+$'), '')
            .replaceAll(RegExp(r'\.$'), '');
      }
      if (text == '-0') text = '0';
      if (text.length <= _coordFieldChars - 2) return text;
    }
    return formatWindowValue(value);
  }

  void _paintGraphCursor(Canvas canvas, Size size, TextStyle textStyle) {
    final rowHeight = size.height / CalculatorBuffer.visibleLineCount;

    final readoutStyle = textStyle.copyWith(fontSize: rowHeight * 0.58);
    final readout = TextPainter(
      text: TextSpan(
        text:
            '${'X=${_coordText(buffer.graphCursorX)}'.padRight(_coordFieldChars)}Y=${_coordText(buffer.graphCursorY)}',
        style: readoutStyle,
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final bandHeight = readout.height + 2;
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - bandHeight, readout.width + 4, bandHeight),
      Paint()..color = Colors.white,
    );
    readout.paint(canvas, Offset(2, size.height - bandHeight + 1));

    if (!buffer.cursorVisible) return;

    final cx =
        buffer.graphCursorPx / (CalculatorBuffer.graphPixelsX - 1) * size.width;
    final cy =
        buffer.graphCursorPy /
        (CalculatorBuffer.graphPixelsY - 1) *
        size.height;

    final gap = rowHeight * 0.12;
    final arm = rowHeight * 0.5;

    final cross = Path()
      ..moveTo(cx - arm, cy)
      ..lineTo(cx - gap, cy)
      ..moveTo(cx + gap, cy)
      ..lineTo(cx + arm, cy)
      ..moveTo(cx, cy - arm)
      ..lineTo(cx, cy - gap)
      ..moveTo(cx, cy + gap)
      ..lineTo(cx, cy + arm);

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(
      cross,
      Paint()
        ..color = _highlightTextColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.butt,
    );
    canvas.drawPath(
      cross,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.butt,
    );
    canvas.restore();
  }

  void _paintHome(Canvas canvas, Size size) {
    final rowHeight = size.height / _rowsOnScreen;

    final textStyle = TextStyle(
      fontFamily: 'Courier',
      fontSize: rowHeight * 0.72,
      color: Colors.black,
      fontWeight: FontWeight.w600,
      height: 1,
    );

    final engine = ExpressionLayoutEngine(
      style: textStyle,
      rowHeight: rowHeight,
    );

    final cursorEndOwner =
        (buffer.isOnEditableLine &&
            buffer.isAtEndOfCurrentBox &&
            buffer.currentBoxOwner is RootToken)
        ? buffer.currentBoxOwner
        : null;

    final leadArrowOwner = buffer.isOnEditableLine
        ? buffer.fractionBeforeCursor
        : null;

    final candidates = buffer.visibleLines;
    final candidateLayouts = <ExpressionLayout>[
      for (int i = 0; i < candidates.length; i++)
        engine.layout(
          candidates[i].tokens,
          cursorEndOwner: (buffer.scrollOffset + i == buffer.cursorRow)
              ? cursorEndOwner
              : null,
          leadArrowOwner: (buffer.scrollOffset + i == buffer.cursorRow)
              ? leadArrowOwner
              : null,
        ),
    ];

    int cursorIdx = candidates.length - 1;
    for (int i = 0; i < candidates.length; i++) {
      if (buffer.scrollOffset + i == buffer.cursorRow) {
        cursorIdx = i;
        break;
      }
    }

    final rows = <_Row>[];

    if (candidates.isNotEmpty) {
      int startIdx = cursorIdx;
      int endIdx = cursorIdx;
      double usedHeight = candidateLayouts[cursorIdx].height;

      while (endIdx + 1 < candidates.length) {
        final h = candidateLayouts[endIdx + 1].height;
        if (usedHeight + h > size.height) break;
        endIdx++;
        usedHeight += h;
      }
      while (startIdx - 1 >= 0) {
        final h = candidateLayouts[startIdx - 1].height;
        if (usedHeight + h > size.height) break;
        startIdx--;
        usedHeight += h;
      }

      for (int i = startIdx; i <= endIdx; i++) {
        rows.add(
          _Row(
            line: candidates[i],
            layout: candidateLayouts[i],
            absoluteIndex: buffer.scrollOffset + i,
          ),
        );
      }
    }

    double scrollY = 0;
    if (rows.length == 1 &&
        buffer.isOnEditableLine &&
        rows.first.absoluteIndex == buffer.cursorRow &&
        rows.first.layout.height > size.height) {
      final located = _locateCursorIn(engine, rows.first, 0);
      if (located != null) {
        final leaf = engine.leafMetricsFor(located.smallText);
        final cursorTop = located.baselineY - leaf.ascent;
        final cursorBottom = located.baselineY + leaf.descent;
        if (cursorBottom > size.height) scrollY = cursorBottom - size.height;
        if (cursorTop - scrollY < 0) scrollY = cursorTop;
        scrollY = scrollY.clamp(0.0, rows.first.layout.height - size.height);
      }
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, -scrollY);

    double y = 0;
    _Row? editableRow;
    double editableTop = 0;

    for (final row in rows) {
      final isSelected =
          !buffer.isOnEditableLine && row.absoluteIndex == buffer.cursorRow;
      final isEditable =
          buffer.isOnEditableLine && row.absoluteIndex == buffer.cursorRow;

      _paintLine(
        canvas: canvas,
        size: size,
        engine: engine,
        row: row,
        top: y,
        textStyle: textStyle,
        isSelected: isSelected,
      );

      if (isEditable) {
        editableRow = row;
        editableTop = y;
      }

      y += row.layout.height;
    }

    if (buffer.cursorVisible && editableRow != null) {
      _paintCursor(
        canvas: canvas,
        engine: engine,
        row: editableRow,
        top: editableTop,
      );
    }

    canvas.restore();
  }

  static const double _yChromeChars = 4.7;

  static const double _windowChromeChars = 11;

  void _paintYEquals(Canvas canvas, Size size) {
    _paintEditorRows(
      canvas,
      size,
      chromeChars: _yChromeChars,
      paintChrome: (engine, style, index, top, ascent) => _paintYChrome(
        canvas: canvas,
        engine: engine,
        textStyle: style,
        fn: buffer.functions[index],
        top: top,
        ascent: ascent,
        styleSelected: index == buffer.cursorRow && buffer.isEditingStyle,
      ),
    );
  }

  // Might change to reuse better
  void _paintWindow(Canvas canvas, Size size) {
    final rowHeight = size.height / CalculatorBuffer.visibleLineCount;

    final titleStyle = TextStyle(
      fontFamily: 'Courier',
      fontSize: rowHeight * 0.75,
      color: Colors.black,
      fontWeight: FontWeight.w600,
      height: 1,
    );
    final title = TextPainter(
      text: TextSpan(text: 'WINDOW', style: titleStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    title.paint(canvas, Offset(0, (rowHeight - title.height) / 2));

    canvas.save();
    canvas.translate(0, rowHeight);
    _paintEditorRows(
      canvas,
      Size(size.width, size.height - rowHeight),
      rowHeightOverride: rowHeight,
      chromeChars: _windowChromeChars,
      paintChrome: (engine, style, index, top, ascent) {
        final leaf = engine.leafMetricsFor(false);
        final tp = TextPainter(
          text: TextSpan(
            text: '${WindowField.values[index].label}=',
            style: style,
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final cellTop = top + ascent - leaf.ascent;
        final cellHeight = leaf.ascent + leaf.descent;
        tp.paint(
          canvas,
          Offset(engine.charWidth, cellTop + (cellHeight - tp.height) / 2),
        );
      },
    );
    canvas.restore();
  }

  void _paintEditorRows(
    Canvas canvas,
    Size size, {
    double? rowHeightOverride,
    required double chromeChars,
    required void Function(
      ExpressionLayoutEngine engine,
      TextStyle style,
      int index,
      double top,
      double ascent,
    )
    paintChrome,
  }) {
    final rowHeight =
        rowHeightOverride ?? size.height / CalculatorBuffer.visibleLineCount;

    final textStyle = TextStyle(
      fontFamily: 'Courier',
      fontSize: rowHeight * 0.75,
      color: Colors.black,
      fontWeight: FontWeight.w600,
      height: 1,
    );

    final engine = ExpressionLayoutEngine(
      style: textStyle,
      rowHeight: rowHeight,
    );

    final exprX = engine.charWidth * chromeChars;
    final exprWidth = size.width - exprX;

    final editing = buffer.isOnEditableLine;

    final cursorEndOwner =
        (editing &&
            buffer.isAtEndOfCurrentBox &&
            buffer.currentBoxOwner is RootToken)
        ? buffer.currentBoxOwner
        : null;

    final leadArrowOwner = editing ? buffer.fractionBeforeCursor : null;

    final all = buffer.lines;
    final layouts = <ExpressionLayout>[
      for (int i = 0; i < all.length; i++)
        engine.layout(
          all[i].tokens,
          cursorEndOwner: i == buffer.cursorRow ? cursorEndOwner : null,
          leadArrowOwner: i == buffer.cursorRow ? leadArrowOwner : null,
        ),
    ];

    final cursorIdx = buffer.cursorRow.clamp(0, all.length - 1);
    int startIdx = cursorIdx;
    int endIdx = cursorIdx;
    double usedHeight = layouts[cursorIdx].height;

    while (endIdx + 1 < all.length) {
      final h = layouts[endIdx + 1].height;
      if (usedHeight + h > size.height) break;
      endIdx++;
      usedHeight += h;
    }
    while (startIdx - 1 >= 0) {
      final h = layouts[startIdx - 1].height;
      if (usedHeight + h > size.height) break;
      startIdx--;
      usedHeight += h;
    }

    final rows = <_Row>[
      for (int i = startIdx; i <= endIdx; i++)
        _Row(line: all[i], layout: layouts[i], absoluteIndex: i),
    ];

    double scrollY = 0;
    if (rows.length == 1 && editing && rows.first.layout.height > size.height) {
      final located = _locateCursorIn(engine, rows.first, 0);
      if (located != null) {
        final leaf = engine.leafMetricsFor(located.smallText);
        final cursorTop = located.baselineY - leaf.ascent;
        final cursorBottom = located.baselineY + leaf.descent;
        if (cursorBottom > size.height) scrollY = cursorBottom - size.height;
        if (cursorTop - scrollY < 0) scrollY = cursorTop;
        scrollY = scrollY.clamp(0.0, rows.first.layout.height - size.height);
      }
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, -scrollY);

    double y = 0;
    _Row? editableRow;
    double editableTop = 0;
    double editableShift = 0;

    for (final row in rows) {
      final isCursorRow = row.absoluteIndex == buffer.cursorRow;
      final isEditable = isCursorRow && editing;

      double shift = 0;
      if (isEditable) {
        final located = _locateCursorIn(engine, row, y);
        if (located != null) {
          final leaf = engine.leafMetricsFor(located.smallText);
          final right = located.x + (located.width ?? leaf.charWidth);
          if (right > exprWidth) shift = right - exprWidth;
        }
        editableRow = row;
        editableTop = y;
        editableShift = shift;
      }

      paintChrome(engine, textStyle, row.absoluteIndex, y, row.layout.ascent);

      canvas.save();
      canvas.clipRect(Rect.fromLTWH(exprX, y, exprWidth, row.layout.height));
      _paintExpression(
        canvas: canvas,
        engine: engine,
        expr: row.layout,
        origin: Offset(exprX - shift, y),
        style: textStyle,
      );
      canvas.restore();

      y += row.layout.height;
    }

    if (buffer.cursorVisible && editableRow != null) {
      _paintCursor(
        canvas: canvas,
        engine: engine,
        row: editableRow,
        top: editableTop,
        originX: exprX - editableShift,
      );
    }

    canvas.restore();
  }

  void _paintYChrome({
    required Canvas canvas,
    required ExpressionLayoutEngine engine,
    required TextStyle textStyle,
    required GraphFunction fn,
    required double top,
    required double ascent,
    required bool styleSelected,
  }) {
    final leaf = engine.leafMetricsFor(false);
    final cw = engine.charWidth;
    final baselineY = top + ascent;
    final cellTop = baselineY - leaf.ascent;
    final cellHeight = leaf.ascent + leaf.descent;

    final highlightStyle = textStyle.copyWith(color: _highlightTextColor);

    void centered(String text, TextStyle style, double left, double width) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          left + (width - tp.width) / 2,
          cellTop + (cellHeight - tp.height) / 2,
        ),
      );
    }

    if (styleSelected) {
      canvas.drawRect(
        Rect.fromLTWH(0, cellTop, cw * 2, cellHeight),
        Paint()..color = Colors.black,
      );
    }

    final side = cw * 0.9;
    final square = Rect.fromCenter(
      center: Offset(cw / 2, cellTop + cellHeight / 2),
      width: side,
      height: side,
    );
    canvas.drawRect(square, Paint()..color = fn.color.color);
    if (styleSelected) {
      canvas.drawRect(
        square,
        Paint()
          ..color = _highlightTextColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    centered(
      fn.lineStyle.glyph,
      styleSelected ? highlightStyle : textStyle,
      cw,
      cw,
    );

    final yPainter = TextPainter(
      text: TextSpan(text: 'Y', style: textStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    final yTop = cellTop + (cellHeight - yPainter.height) / 2;
    yPainter.paint(canvas, Offset(cw * 2, yTop));

    final digitPainter = TextPainter(
      text: TextSpan(
        text: '${fn.index + 1}',
        style: textStyle.copyWith(fontSize: (textStyle.fontSize ?? 12) * 0.62),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    digitPainter.paint(
      canvas,
      Offset(
        cw * 3,
        yTop + yPainter.height - digitPainter.height + cellHeight * 0.12,
      ),
    );

    const equalsLeft = 3.7;
    if (fn.isDefined) {
      canvas.drawRect(
        Rect.fromLTWH(cw * equalsLeft, cellTop, cw, cellHeight),
        Paint()..color = Colors.black,
      );
    }
    centered(
      '=',
      fn.isDefined ? highlightStyle : textStyle,
      cw * equalsLeft,
      cw,
    );
  }

  void _paintLine({
    required Canvas canvas,
    required Size size,
    required ExpressionLayoutEngine engine,
    required _Row row,
    required double top,
    required TextStyle textStyle,
    required bool isSelected,
  }) {
    final availableWidth = size.width;
    final layout = row.layout;

    double contentX = 0;
    double dotLeaderWidth = 0;

    if (row.line.isResult) {
      final leftover = availableWidth - layout.width;
      if (leftover > 0) {
        dotLeaderWidth = leftover;
        contentX = leftover;
      } else {
        contentX = availableWidth - layout.width;
      }
    } else if (layout.width > availableWidth) {
      contentX = availableWidth - layout.width;
    }

    if (isSelected) {
      final left = contentX.clamp(0.0, availableWidth);
      final right = (contentX + layout.width).clamp(0.0, availableWidth);
      canvas.drawRect(
        Rect.fromLTWH(left, top, right - left, layout.height),
        Paint()..color = Colors.black,
      );
    }

    final style = isSelected
        ? textStyle.copyWith(color: _highlightTextColor)
        : textStyle;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, top, availableWidth, layout.height));

    if (dotLeaderWidth > 0) {
      _paintDotLeader(
        canvas: canvas,
        style: textStyle,
        width: dotLeaderWidth,
        charWidth: engine.charWidth,
        baselineY: top + layout.ascent,
      );
    }

    _paintExpression(
      canvas: canvas,
      engine: engine,
      expr: layout,
      origin: Offset(contentX, top),
      style: style,
    );

    canvas.restore();
  }

  void _paintDotLeader({
    required Canvas canvas,
    required TextStyle style,
    required double width,
    required double charWidth,
    required double baselineY,
  }) {
    final dotPainter = TextPainter(
      text: TextSpan(text: '.', style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    final dotCount = (width / charWidth).floor();
    final dotY = baselineY - dotPainter.height * 0.7;

    for (int i = 0; i < dotCount; i++) {
      dotPainter.paint(canvas, Offset(i * charWidth + 1, dotY));
    }
  }

  void _paintExpression({
    required Canvas canvas,
    required ExpressionLayoutEngine engine,
    required ExpressionLayout expr,
    required Offset origin,
    required TextStyle style,
  }) {
    double x = origin.dx;
    final baselineY = origin.dy + expr.ascent;

    for (final tl in expr.tokens) {
      _paintToken(
        canvas: canvas,
        engine: engine,
        tl: tl,
        x: x,
        baselineY: baselineY,
        style: style,
      );
      x += tl.width;
    }
  }

  void _paintToken({
    required Canvas canvas,
    required ExpressionLayoutEngine engine,
    required TokenLayout tl,
    required double x,
    required double baselineY,
    required TextStyle style,
  }) {
    final token = tl.token;
    final rowHeight = engine.rowHeight;
    final scale = tl.scaleRelativeTo(engine.baseFontSize);

    if (token is FractionToken) {
      final barY = baselineY - tl.barRise;

      _paintExpression(
        canvas: canvas,
        engine: engine,
        expr: tl.child!,
        origin: Offset(
          x + tl.numeratorX,
          baselineY - tl.numeratorRise - tl.child!.ascent,
        ),
        style: style,
      );
      _paintExpression(
        canvas: canvas,
        engine: engine,
        expr: tl.child2!,
        origin: Offset(
          x + tl.denominatorX,
          baselineY + tl.denominatorDrop - tl.child2!.ascent,
        ),
        style: style,
      );

      canvas.drawLine(
        Offset(x + tl.barStart, barY),
        Offset(x + tl.barStart + tl.barWidth, barY),
        Paint()
          ..color = style.color ?? Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = (2 * scale).clamp(1.0, 2.0)
          ..strokeCap = StrokeCap.butt,
      );
      return;
    }

    if (token is ExponentToken) {
      final raise = rowHeight * kSuperscriptRaise * scale;
      final childBaseline = baselineY - raise;

      _paintExpression(
        canvas: canvas,
        engine: engine,
        expr: tl.child!,
        origin: Offset(x, childBaseline - tl.child!.ascent),
        style: style,
      );
      return;
    }

    if (token is RootToken) {
      final charWidth = engine.charWidth * scale;
      final tickWidth = charWidth * kRadicalTickWidth;
      final trailingPad = charWidth * kRadicalTrailingPad;
      final barGap = rowHeight * kRadicalBarGap * scale;
      final barY = baselineY - tl.child!.ascent - barGap * 0.35;

      final barWidth = tl.width - tickWidth - trailingPad;

      final tickPaint = Paint()
        ..color = style.color ?? Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2 * scale).clamp(1.0, 2.0)
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;

      final tick = Path()
        ..moveTo(x, baselineY - tl.descent - rowHeight * 0.1 * scale)
        ..lineTo(x + tickWidth * 0.35, baselineY + tl.descent)
        ..lineTo(x + tickWidth, barY);

      canvas.drawPath(tick, tickPaint);

      canvas.drawLine(
        Offset(x + tickWidth, barY),
        Offset(x + tickWidth + barWidth, barY),
        tickPaint,
      );

      _paintExpression(
        canvas: canvas,
        engine: engine,
        expr: tl.child!,
        origin: Offset(x + tickWidth, baselineY - tl.child!.ascent),
        style: style,
      );
      return;
    }

    if (tl.placements != null) {
      _paintTemplate(
        canvas: canvas,
        engine: engine,
        tl: tl,
        x: x,
        baselineY: baselineY,
        style: style,
      );
      return;
    }

    final painter = TextPainter(
      text: TextSpan(
        text: token.displayText,
        style: style.copyWith(fontSize: tl.fontSize),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final boxTop = baselineY - tl.ascent;
    final centeredY = boxTop + ((tl.ascent + tl.descent - painter.height) / 2);

    painter.paint(canvas, Offset(x + 1, centeredY));
  }

  void _paintLabel({
    required Canvas canvas,
    required TextStyle style,
    required String text,
    required double fontSize,
    required double x,
    required double baselineY,
    required double ascent,
    required double descent,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final top = baselineY - ascent;
    painter.paint(
      canvas,
      Offset(x + 1, top + ((ascent + descent - painter.height) / 2)),
    );
  }

  void _paintTemplate({
    required Canvas canvas,
    required ExpressionLayoutEngine engine,
    required TokenLayout tl,
    required double x,
    required double baselineY,
    required TextStyle style,
  }) {
    final token = tl.token;
    final rowHeight = engine.rowHeight;
    final scale = tl.scaleRelativeTo(engine.baseFontSize);
    final charWidth = engine.charWidth * scale;
    final ascent = rowHeight * 0.78 * scale;
    final descent = rowHeight * 0.22 * scale;
    final placements = tl.placements!;

    for (final p in placements) {
      _paintExpression(
        canvas: canvas,
        engine: engine,
        expr: p.layout,
        origin: Offset(x + p.dx, baselineY + p.dy - p.layout.ascent),
        style: style,
      );
    }

    final linePaint = Paint()
      ..color = style.color ?? Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = (2 * scale).clamp(1.0, 2.0)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    if (token is AbsToken) {
      final bar = tl.aux * 0.5;
      final top = baselineY - tl.ascent;
      final bottom = baselineY + tl.descent;
      canvas.drawLine(Offset(x + bar, top), Offset(x + bar, bottom), linePaint);
      canvas.drawLine(
        Offset(x + tl.width - bar, top),
        Offset(x + tl.width - bar, bottom),
        linePaint,
      );
      return;
    }

    if (token is NthRootToken) {
      final tickWidth = charWidth * kRadicalTickWidth;
      final trailingPad = charWidth * kRadicalTrailingPad;
      final barGap = rowHeight * kRadicalBarGap * scale;
      final radicand = placements[1].layout;

      final left = x + tl.aux;
      final barY = baselineY - radicand.ascent - barGap * 0.35;
      final barWidth = tl.width - tl.aux - tickWidth - trailingPad;

      final tick = Path()
        ..moveTo(left, baselineY - tl.descent - rowHeight * 0.1 * scale)
        ..lineTo(left + tickWidth * 0.35, baselineY + tl.descent)
        ..lineTo(left + tickWidth, barY);

      canvas.drawPath(tick, linePaint);
      canvas.drawLine(
        Offset(left + tickWidth, barY),
        Offset(left + tickWidth + barWidth, barY),
        linePaint,
      );
      return;
    }

    if (token is LogBaseToken) {
      final value = placements[1];

      _paintLabel(
        canvas: canvas,
        style: style,
        text: 'log',
        fontSize: tl.fontSize,
        x: x,
        baselineY: baselineY,
        ascent: ascent,
        descent: descent,
      );
      _paintLabel(
        canvas: canvas,
        style: style,
        text: '(',
        fontSize: tl.fontSize,
        x: x + value.dx - charWidth,
        baselineY: baselineY,
        ascent: ascent,
        descent: descent,
      );
      _paintLabel(
        canvas: canvas,
        style: style,
        text: ')',
        fontSize: tl.fontSize,
        x: x + value.dx + value.layout.width,
        baselineY: baselineY,
        ascent: ascent,
        descent: descent,
      );
      return;
    }

    if (token is SigmaToken) {
      final lower = placements[0];
      final smallScale = scale * kExponentScale;

      _paintLabel(
        canvas: canvas,
        style: style,
        text: 'Σ',
        fontSize: tl.fontSize,
        x: x + (tl.aux - charWidth) / 2,
        baselineY: baselineY,
        ascent: ascent,
        descent: descent,
      );
      _paintLabel(
        canvas: canvas,
        style: style,
        text: 'X=',
        fontSize: engine.baseFontSize * smallScale,
        x: x + lower.dx - charWidth * kExponentScale * 2,
        baselineY: baselineY + lower.dy,
        ascent: rowHeight * 0.78 * smallScale,
        descent: rowHeight * 0.22 * smallScale,
      );
      return;
    }

    if (token is MixedFractionToken) {
      final barY = baselineY - tl.barRise;
      canvas.drawLine(
        Offset(x + tl.barStart, barY),
        Offset(x + tl.barStart + tl.barWidth, barY),
        linePaint,
      );
    }
  }

  void _paintCursor({
    required Canvas canvas,
    required ExpressionLayoutEngine engine,
    required _Row row,
    required double top,
    double originX = 0,
  }) {
    final located = _locateCursorIn(engine, row, top, originX: originX);

    if (located == null) return;

    final leaf = engine.leafMetricsFor(located.smallText);

    final rect = Rect.fromLTWH(
      located.x,
      located.baselineY - leaf.ascent,
      located.width ?? leaf.charWidth,
      leaf.ascent + leaf.descent,
    );

    String? modeSymbol;
    switch (buffer.mode) {
      case ButtonMode.normal:
        modeSymbol = null;
        break;
      case ButtonMode.second:
        modeSymbol = '↑';
        break;
      case ButtonMode.alpha:
      case ButtonMode.alphaLock:
        modeSymbol = 'A';
        break;
    }

    if (modeSymbol != null) {
      canvas.drawRect(rect, Paint()..color = Colors.black);

      final glyph = TextPainter(
        text: TextSpan(
          text: modeSymbol,
          style: TextStyle(
            color: _highlightTextColor,
            fontWeight: FontWeight.bold,
            fontSize: leaf.fontSize,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      glyph.paint(
        canvas,
        Offset(
          rect.center.dx - glyph.width / 2,
          rect.center.dy - glyph.height / 2,
        ),
      );
      return;
    }

    final showLeftArrow = buffer.fractionBeforeCursor != null;
    final showExitArrow =
        buffer.currentBoxOwner is RootToken && buffer.isAtEndOfCurrentBox;

    if (showExitArrow || showLeftArrow) {
      final arrow = TextPainter(
        text: TextSpan(
          text: showLeftArrow ? '←' : '→',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: leaf.fontSize,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      arrow.paint(
        canvas,
        Offset(
          rect.left + (rect.width - arrow.width) / 2,
          rect.top + (rect.height - arrow.height) / 2,
        ),
      );
    } else if (buffer.overwriteMode) {
      canvas.drawRect(rect, Paint()..color = Colors.black);
    } else {
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, 2, rect.height),
        Paint()..color = Colors.black,
      );
    }
  }

  _CursorLocation? _locateCursorIn(
    ExpressionLayoutEngine engine,
    _Row row,
    double top, {
    double originX = 0,
  }) {
    return _locateCursor(
      expr: row.layout,
      path: buffer.cursorPath,
      level: 0,
      originX: originX,
      baselineY: top + row.layout.ascent,
      smallText: false,
      engine: engine,
    );
  }

  _CursorLocation? _locateCursor({
    required ExpressionLayout expr,
    required List<CursorPosition> path,
    required int level,
    required double originX,
    required double baselineY,
    required bool smallText,
    required ExpressionLayoutEngine engine,
  }) {
    if (level >= path.length) return null;

    final pos = path[level];
    final leaf = engine.leafMetricsFor(smallText);

    double x = originX;
    for (int i = 0; i < pos.tokenIndex && i < expr.tokens.length; i++) {
      x += expr.tokens[i].width;
    }

    if (level == path.length - 1) {
      x += pos.offset * leaf.charWidth;

      double? width;
      if (pos.tokenIndex < expr.tokens.length) {
        final under = expr.tokens[pos.tokenIndex];
        if (under.token is! BoxToken &&
            under.token.cursorLength == 1 &&
            under.token.displayText.length > 1) {
          width = under.width;
        }
      }

      return _CursorLocation(
        x: x,
        baselineY: baselineY,
        smallText: smallText,
        width: width,
      );
    }

    if (pos.tokenIndex >= expr.tokens.length) return null;
    final tl = expr.tokens[pos.tokenIndex];
    final boxToken = tl.token;
    if (boxToken is! BoxToken || tl.child == null) return null;

    final scale = tl.scaleRelativeTo(engine.baseFontSize);

    double childOriginX = x;
    double childBaselineY;
    bool childSmallText;

    final placements = tl.placements;
    if (placements != null) {
      final placement = placements[path[level + 1].part];
      return _locateCursor(
        expr: placement.layout,
        path: path,
        level: level + 1,
        originX: x + placement.dx,
        baselineY: baselineY + placement.dy,
        smallText: placement.small,
        engine: engine,
      );
    }

    ExpressionLayout childLayout = tl.child!;

    if (boxToken is FractionToken) {
      final inDenominator = path[level + 1].part == 1;
      childLayout = inDenominator ? tl.child2! : tl.child!;
      childOriginX += inDenominator ? tl.denominatorX : tl.numeratorX;
      childBaselineY = inDenominator
          ? baselineY + tl.denominatorDrop
          : baselineY - tl.numeratorRise;
      childSmallText = true;
    } else if (boxToken is ExponentToken) {
      childBaselineY = baselineY - engine.rowHeight * kSuperscriptRaise * scale;
      childSmallText = true;
    } else {
      childOriginX += leaf.charWidth * kRadicalTickWidth;
      childBaselineY = baselineY;
      childSmallText = smallText;
    }

    return _locateCursor(
      expr: childLayout,
      path: path,
      level: level + 1,
      originX: childOriginX,
      baselineY: childBaselineY,
      smallText: childSmallText,
      engine: engine,
    );
  }

  @override
  bool shouldRepaint(covariant CalculatorPainter oldDelegate) {
    return true;
  }
}

class _Row {
  final CalcLine line;
  final ExpressionLayout layout;
  final int absoluteIndex;

  _Row({required this.line, required this.layout, required this.absoluteIndex});
}

class _CursorLocation {
  final double x;
  final double baselineY;
  final bool smallText;

  final double? width;

  _CursorLocation({
    required this.x,
    required this.baselineY,
    required this.smallText,
    this.width,
  });
}
