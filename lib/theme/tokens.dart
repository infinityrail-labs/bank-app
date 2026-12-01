/// Design tokens: the same values Tailwind CSS uses (colour palette, 4-point spacing scale, radii, shadows),
/// so the app has one consistent visual language. Nothing here is a widget; it is just named values.
library;

import 'package:flutter/material.dart';

/// Tailwind's slate, indigo, emerald, amber, rose and violet palettes (the shades the app uses).
abstract final class Tw {
  static const slate50 = Color(0xFFF8FAFC);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate700 = Color(0xFF334155);
  static const slate800 = Color(0xFF1E293B);
  static const slate900 = Color(0xFF0F172A);
  static const slate950 = Color(0xFF020617);

  static const indigo50 = Color(0xFFEEF2FF);
  static const indigo100 = Color(0xFFE0E7FF);
  static const indigo200 = Color(0xFFC7D2FE);
  static const indigo300 = Color(0xFFA5B4FC);
  static const indigo400 = Color(0xFF818CF8);
  static const indigo500 = Color(0xFF6366F1);
  static const indigo600 = Color(0xFF4F46E5);
  static const indigo700 = Color(0xFF4338CA);
  static const indigo800 = Color(0xFF3730A3);
  static const indigo900 = Color(0xFF312E81);

  static const violet500 = Color(0xFF8B5CF6);
  static const violet600 = Color(0xFF7C3AED);

  static const emerald50 = Color(0xFFECFDF5);
  static const emerald100 = Color(0xFFD1FAE5);
  static const emerald400 = Color(0xFF34D399);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);
  static const emerald900 = Color(0xFF064E3B);

  static const amber50 = Color(0xFFFFFBEB);
  static const amber100 = Color(0xFFFEF3C7);
  static const amber400 = Color(0xFFFBBF24);
  static const amber700 = Color(0xFFB45309);
  static const amber900 = Color(0xFF78350F);

  static const rose50 = Color(0xFFFFF1F2);
  static const rose100 = Color(0xFFFFE4E6);
  static const rose400 = Color(0xFFFB7185);
  static const rose600 = Color(0xFFE11D48);
  static const rose700 = Color(0xFFBE123C);
  static const rose900 = Color(0xFF881337);
}

/// Tailwind's 4-point spacing scale: `Sp.x4` is Tailwind's `p-4` (16 logical pixels).
abstract final class Sp {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;
  static const double x16 = 64;
}

/// Tailwind's border radii: `rounded-md`, `rounded-lg`, `rounded-xl`, `rounded-2xl`.
abstract final class Rad {
  static const double md = 6;
  static const double lg = 8;
  static const double xl = 12;
  static const double x2l = 16;
  static const double x3l = 24;
}

/// Soft shadows in the style of Tailwind's `shadow-sm`, `shadow-md` and `shadow-lg` (also close to
/// Material UI's elevation 1, 4 and 8).
abstract final class Elev {
  static const sm = [
    BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1))
  ];
  static const md = [
    BoxShadow(
        color: Color(0x1A000000),
        blurRadius: 6,
        spreadRadius: -1,
        offset: Offset(0, 4)),
    BoxShadow(
        color: Color(0x1A000000),
        blurRadius: 4,
        spreadRadius: -2,
        offset: Offset(0, 2)),
  ];
  static const lg = [
    BoxShadow(
        color: Color(0x1A000000),
        blurRadius: 15,
        spreadRadius: -3,
        offset: Offset(0, 10)),
    BoxShadow(
        color: Color(0x1A000000),
        blurRadius: 6,
        spreadRadius: -4,
        offset: Offset(0, 4)),
  ];
}

/// Breakpoints like Tailwind's `md` (768) and `lg` (1024).
abstract final class Bp {
  static const double md = 768;
  static const double lg = 1024;
}

/// WCAG contrast ratio between two colours (4.5 or more is "AA" for normal text).
double contrastRatio(Color a, Color b) {
  double lum(Color c) {
    double channel(double v) =>
        v <= 0.03928 ? v / 12.92 : _pow((v + 0.055) / 1.055, 2.4);
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  final l1 = lum(a);
  final l2 = lum(b);
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

double _pow(double base, double exponent) {
  // exp(exponent * ln(base)) without importing dart:math into every file that needs contrast.
  return _exp(exponent * _ln(base));
}

double _ln(double x) {
  // Series for ln via atanh: ln(x) = 2 * atanh((x - 1) / (x + 1)); accurate for x in (0.05, 20).
  var y = (x - 1) / (x + 1);
  final y2 = y * y;
  var sum = 0.0;
  var term = y;
  for (var n = 1; n < 80; n += 2) {
    sum += term / n;
    term *= y2;
  }
  y = 2 * sum;
  return y;
}

double _exp(double x) {
  var sum = 1.0;
  var term = 1.0;
  for (var n = 1; n < 60; n++) {
    term *= x / n;
    sum += term;
  }
  return sum;
}

/// The Aurora identity: a deep night sky with soft northern-light glows. Used for the background blobs,
/// the logo, highlights and charts. (Tailwind teal-400, violet-600 and fuchsia-500, plus a deep night base.)
abstract final class Aurora {
  static const teal = Color(0xFF2DD4BF);
  static const tealDeep = Color(0xFF0D9488);
  static const violet = Color(0xFF7C3AED);
  static const fuchsia = Color(0xFFD946EF);
  static const night = Color(0xFF070B1A);
  static const nightRaised = Color(0xFF0E1530);

  /// The signature gradient: teal into violet into fuchsia.
  static const signature = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [teal, violet, fuchsia]);

  /// Money in is teal, money out is violet-pink, so charts read the same everywhere.
  static const moneyIn = teal;
  static const moneyOut = Color(0xFFA78BFA);
}
