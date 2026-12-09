import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Material window size classes: the app is laid out for the phone
/// (compact) and restructures, rather than stretches, on wider windows.
enum WindowSize { compact, medium, expanded }

WindowSize windowSizeFor(double width) => width < 600
    ? WindowSize.compact
    : width < 840
    ? WindowSize.medium
    : WindowSize.expanded;

WindowSize windowSizeOf(BuildContext context) =>
    windowSizeFor(MediaQuery.sizeOf(context).width);

/// The widest a single column of lists and details gets: past it, lines
/// get too long to scan and a laptop shows mostly empty rows.
const readableContentWidth = 720.0;

/// Space on each side that centres a column of [maxWidth] in a window
/// [width] wide, never less than [minSide] (the phone's usual margin).
double centeredInset(
  double width, {
  double maxWidth = readableContentWidth,
  double minSide = 16,
}) => math.max(minSide, (width - maxWidth) / 2);

/// Padding for a full-window scroll view whose content stays a centred
/// column: the scroll view itself still spans the window, so the scrollbar,
/// pull-to-refresh and mouse-wheel scrolling work from anywhere.
EdgeInsets centeredPadding(
  BuildContext context, {
  double top = 0,
  double bottom = 0,
  double side = 16,
  double maxWidth = readableContentWidth,
}) {
  final inset = centeredInset(
    MediaQuery.sizeOf(context).width,
    maxWidth: maxWidth,
    minSide: side,
  );
  return EdgeInsets.fromLTRB(inset, top, inset, bottom);
}
