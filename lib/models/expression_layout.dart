import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'calc_token.dart';

const double kSuperscriptRaise = 0.62;

const double kRadicalBarGap = 0.28;

const double kRadicalTickWidth = 0.62;

const double kRadicalTrailingPad = 0.12;

// Placeholder
const String kEmptyBoxGlyph = '▭';

const double kExponentScale = 0.65;

const double kFractionBarGap = 0.08;

const double kFractionAxis = 0.28;

const double kFractionSidePad = 0.15;

const double kAbsBarPad = 0.3;

const double kLogBaseDrop = 0.24;

const double kSigmaGap = 0.12;

const double kTemplateBodyGap = 0.2;

const int kMaxFractionDepth = 4;

const int kMaxPowerDepth = 4;

const int kMaxRootDepth = 4;

const double kMaxLineHeightRows = 8.5;

class PartPlacement {
  final ExpressionLayout layout;

  final double dx;

  final double dy;

  final bool small;

  const PartPlacement({
    required this.layout,
    required this.dx,
    required this.dy,
    required this.small,
  });
}

class TokenLayout {
  final CalcToken token;
  final double width;
  final double ascent;
  final double descent;

  final double fontSize;

  final ExpressionLayout? child;

  final ExpressionLayout? child2;
  final double numeratorX;
  final double denominatorX;
  final double numeratorRise;
  final double denominatorDrop;
  final double barRise;
  final double barStart;
  final double barWidth;

  final double leadPad;

  final List<PartPlacement>? placements;

  final double aux;

  TokenLayout({
    required this.token,
    required this.width,
    required this.ascent,
    required this.descent,
    required this.fontSize,
    this.child,
    this.child2,
    this.numeratorX = 0,
    this.denominatorX = 0,
    this.numeratorRise = 0,
    this.denominatorDrop = 0,
    this.barRise = 0,
    this.barStart = 0,
    this.barWidth = 0,
    this.leadPad = 0,
    this.placements,
    this.aux = 0,
  });

  double get height => ascent + descent;

  double scaleRelativeTo(double baseFontSize) =>
      baseFontSize == 0 ? 1 : fontSize / baseFontSize;
}

class ExpressionLayout {
  final List<TokenLayout> tokens;
  final double width;
  final double ascent;
  final double descent;

  ExpressionLayout({
    required this.tokens,
    required this.width,
    required this.ascent,
    required this.descent,
  });

  double get height => ascent + descent;
}

enum EmptyStyle { none, glyph }

class ExpressionLayoutEngine {
  final TextStyle style;
  final double rowHeight;

  final double charWidth;

  final double _baseFontSize;
  final Map<bool, _Metrics> _metricsCache = {};

  ExpressionLayoutEngine({required this.style, required this.rowHeight})
    : _baseFontSize = style.fontSize ?? rowHeight * 0.72,
      charWidth = _measureCharWidth(style, style.fontSize ?? rowHeight * 0.72);

  ExpressionLayoutEngine.forMeasuring()
    : style = const TextStyle(),
      rowHeight = 1.0,
      charWidth = 0.6,
      _baseFontSize = 0.72;

  static double _measureCharWidth(TextStyle style, double fontSize) {
    final tp = TextPainter(
      text: TextSpan(
        text: '0',
        style: style.copyWith(fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return tp.width;
  }

  double get baseFontSize => _baseFontSize;

  _Metrics _metricsFor(bool smallText) {
    return _metricsCache.putIfAbsent(smallText, () {
      final scale = smallText ? kExponentScale : 1.0;
      return _Metrics(
        fontSize: _baseFontSize * scale,
        ascent: rowHeight * 0.78 * scale,
        descent: rowHeight * 0.22 * scale,
        charWidth: charWidth * scale,
        scale: scale,
      );
    });
  }

  ({double ascent, double descent, double charWidth, double fontSize})
  leafMetricsFor(bool smallText) {
    final m = _metricsFor(smallText);
    return (
      ascent: m.ascent,
      descent: m.descent,
      charWidth: m.charWidth,
      fontSize: m.fontSize,
    );
  }

  ExpressionLayout layout(
    List<CalcToken> tokens, {
    bool smallText = false,
    EmptyStyle emptyStyle = EmptyStyle.none,
    BoxToken? cursorEndOwner,
    FractionToken? leadArrowOwner,
  }) {
    final m = _metricsFor(smallText);

    if (tokens.isEmpty) {
      switch (emptyStyle) {
        case EmptyStyle.none:
          return ExpressionLayout(
            tokens: const [],
            width: 0,
            ascent: m.ascent,
            descent: m.descent,
          );
        case EmptyStyle.glyph:
          final placeholder = _layoutToken(
            _EmptyBoxPlaceholderToken(),
            smallText,
            cursorEndOwner,
            leadArrowOwner,
          );
          return ExpressionLayout(
            tokens: [placeholder],
            width: placeholder.width,
            ascent: placeholder.ascent,
            descent: placeholder.descent,
          );
      }
    }

    final layouts = <TokenLayout>[];
    double width = 0;
    double ascent = m.ascent;
    double descent = m.descent;

    for (final token in tokens) {
      final tl = _layoutToken(token, smallText, cursorEndOwner, leadArrowOwner);
      layouts.add(tl);
      width += tl.width;
      if (tl.ascent > ascent) ascent = tl.ascent;
      if (tl.descent > descent) descent = tl.descent;
    }

    return ExpressionLayout(
      tokens: layouts,
      width: width,
      ascent: ascent,
      descent: descent,
    );
  }

  TokenLayout _layoutToken(
    CalcToken token,
    bool smallText,
    BoxToken? cursorEndOwner,
    FractionToken? leadArrowOwner,
  ) {
    final m = _metricsFor(smallText);

    if (token is FractionToken) {
      final top = layout(
        token.numerator,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final bottom = layout(
        token.denominator,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );

      final gap = rowHeight * kFractionBarGap * m.scale;
      final axis = rowHeight * kFractionAxis * m.scale;
      final side = m.charWidth * kFractionSidePad;
      final lead = identical(token, leadArrowOwner) ? m.charWidth : 0.0;

      final inner = math.max(top.width, bottom.width);
      final barWidth = inner + 2 * side;

      return TokenLayout(
        token: token,
        width: lead + barWidth,
        ascent: axis + gap + top.height,
        descent: bottom.height + gap - axis,
        fontSize: m.fontSize,
        child: top,
        child2: bottom,
        numeratorX: lead + side + (inner - top.width) / 2,
        denominatorX: lead + side + (inner - bottom.width) / 2,
        numeratorRise: axis + gap + top.descent,
        denominatorDrop: gap + bottom.ascent - axis,
        barRise: axis,
        barStart: lead,
        barWidth: barWidth,
        leadPad: lead,
      );
    }

    if (token is ExponentToken) {
      final child = layout(
        token.children,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final raise = rowHeight * kSuperscriptRaise * m.scale;

      return TokenLayout(
        token: token,
        width: child.width,
        ascent: raise + child.ascent,
        descent: 0,
        fontSize: m.fontSize,
        child: child,
      );
    }

    if (token is RootToken) {
      final child = layout(
        token.children,
        smallText: smallText,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final tickWidth = m.charWidth * kRadicalTickWidth;
      final barGap = rowHeight * kRadicalBarGap * m.scale;
      final trailingPad = m.charWidth * kRadicalTrailingPad;

      var contentWidth = child.width;
      if (identical(token, cursorEndOwner)) {
        contentWidth += m.charWidth;
      }

      return TokenLayout(
        token: token,
        width: tickWidth + contentWidth + trailingPad,
        ascent: child.ascent + barGap,
        descent: child.descent,
        fontSize: m.fontSize,
        child: child,
      );
    }

    if (token is AbsToken) {
      final inner = layout(
        token.children,
        smallText: smallText,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final pad = m.charWidth * kAbsBarPad;

      return TokenLayout(
        token: token,
        width: inner.width + 2 * pad,
        ascent: inner.ascent,
        descent: inner.descent,
        fontSize: m.fontSize,
        child: inner,
        aux: pad,
        placements: [
          PartPlacement(layout: inner, dx: pad, dy: 0, small: smallText),
        ],
      );
    }

    if (token is NthRootToken) {
      final index = layout(
        token.index,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final radicand = layout(
        token.radicand,
        smallText: smallText,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final tickWidth = m.charWidth * kRadicalTickWidth;
      final barGap = rowHeight * kRadicalBarGap * m.scale;
      final trailingPad = m.charWidth * kRadicalTrailingPad;

      final indexRise = (radicand.ascent + barGap) * 0.45;

      return TokenLayout(
        token: token,
        width: index.width + tickWidth + radicand.width + trailingPad,
        ascent: math.max(radicand.ascent + barGap, indexRise + index.ascent),
        descent: radicand.descent,
        fontSize: m.fontSize,
        child: index,
        aux: index.width,
        placements: [
          PartPlacement(layout: index, dx: 0, dy: -indexRise, small: true),
          PartPlacement(
            layout: radicand,
            dx: index.width + tickWidth,
            dy: 0,
            small: smallText,
          ),
        ],
      );
    }

    if (token is LogBaseToken) {
      final base = layout(
        token.base,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final value = layout(
        token.value,
        smallText: smallText,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final drop = rowHeight * kLogBaseDrop * m.scale;
      final logWidth = m.charWidth * 3;

      return TokenLayout(
        token: token,
        width: logWidth + base.width + m.charWidth + value.width + m.charWidth,
        ascent: math.max(m.ascent, value.ascent),
        descent: math.max(
          drop + base.descent,
          math.max(m.descent, value.descent),
        ),
        fontSize: m.fontSize,
        child: base,
        placements: [
          PartPlacement(layout: base, dx: logWidth, dy: drop, small: true),
          PartPlacement(
            layout: value,
            dx: logWidth + base.width + m.charWidth,
            dy: 0,
            small: smallText,
          ),
        ],
      );
    }

    if (token is SigmaToken) {
      final lower = layout(
        token.lower,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final upper = layout(
        token.upper,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final body = layout(
        token.body,
        smallText: smallText,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );

      final small = _metricsFor(true);
      final gap = rowHeight * kSigmaGap * m.scale;
      final labelWidth = small.charWidth * 2;
      final lowerRow = labelWidth + lower.width;
      final column = math.max(m.charWidth, math.max(upper.width, lowerRow));
      final bodyGap = m.charWidth * kTemplateBodyGap;

      final upperDy = -(m.ascent + gap + upper.descent);
      final lowerDy = m.descent + gap + lower.ascent;

      return TokenLayout(
        token: token,
        width: column + bodyGap + body.width,
        ascent: math.max(m.ascent + gap + upper.height, body.ascent),
        descent: math.max(m.descent + gap + lower.height, body.descent),
        fontSize: m.fontSize,
        child: lower,
        aux: column,
        placements: [
          PartPlacement(
            layout: lower,
            dx: (column - lowerRow) / 2 + labelWidth,
            dy: lowerDy,
            small: true,
          ),
          PartPlacement(
            layout: upper,
            dx: (column - upper.width) / 2,
            dy: upperDy,
            small: true,
          ),
          PartPlacement(
            layout: body,
            dx: column + bodyGap,
            dy: 0,
            small: smallText,
          ),
        ],
      );
    }

    if (token is MixedFractionToken) {
      final whole = layout(
        token.whole,
        smallText: smallText,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final top = layout(
        token.numerator,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );
      final bottom = layout(
        token.denominator,
        smallText: true,
        emptyStyle: EmptyStyle.glyph,
        cursorEndOwner: cursorEndOwner,
        leadArrowOwner: leadArrowOwner,
      );

      final gap = rowHeight * kFractionBarGap * m.scale;
      final axis = rowHeight * kFractionAxis * m.scale;
      final side = m.charWidth * kFractionSidePad;

      final inner = math.max(top.width, bottom.width);
      final barWidth = inner + 2 * side;

      return TokenLayout(
        token: token,
        width: whole.width + barWidth,
        ascent: math.max(whole.ascent, axis + gap + top.height),
        descent: math.max(whole.descent, bottom.height + gap - axis),
        fontSize: m.fontSize,
        child: whole,
        barRise: axis,
        barStart: whole.width,
        barWidth: barWidth,
        placements: [
          PartPlacement(layout: whole, dx: 0, dy: 0, small: smallText),
          PartPlacement(
            layout: top,
            dx: whole.width + side + (inner - top.width) / 2,
            dy: -(axis + gap + top.descent),
            small: true,
          ),
          PartPlacement(
            layout: bottom,
            dx: whole.width + side + (inner - bottom.width) / 2,
            dy: gap + bottom.ascent - axis,
            small: true,
          ),
        ],
      );
    }

    return TokenLayout(
      token: token,
      width: m.charWidth * token.displayText.length,
      ascent: m.ascent,
      descent: m.descent,
      fontSize: m.fontSize,
    );
  }
}

class _EmptyBoxPlaceholderToken extends CalcToken {
  @override
  String get displayText => kEmptyBoxGlyph;
}

class _Metrics {
  final double fontSize;
  final double ascent;
  final double descent;
  final double charWidth;
  final double scale;

  _Metrics({
    required this.fontSize,
    required this.ascent,
    required this.descent,
    required this.charWidth,
    required this.scale,
  });
}
