import 'package:flutter/material.dart';

// Same look as the web admin: indigo primary, soft grey-blue background, white rounded cards, Plus Jakarta Sans.
const _primary = Color(0xFF4F46E5);
const _ink = Color(0xFF1B2133);
const _muted = Color(0xFF6B7285);
const _border = Color(0xFFE4E7EF);
const _background = Color(0xFFF7F8FC);

final _scheme = ColorScheme.fromSeed(seedColor: _primary, brightness: Brightness.light).copyWith(
  primary: _primary,
  onPrimary: Colors.white,
  surface: Colors.white,
  onSurface: _ink,
  onSurfaceVariant: _muted,
  outlineVariant: _border,
);

final _radius = BorderRadius.circular(12);

final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'PlusJakartaSans',
  colorScheme: _scheme,
  scaffoldBackgroundColor: _background,
  appBarTheme: const AppBarTheme(
    centerTitle: false,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: Colors.white,
    foregroundColor: _ink,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 18, fontWeight: FontWeight.w700, color: _ink),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: _radius, side: const BorderSide(color: _border)),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    indicatorColor: _primary.withValues(alpha: 0.12),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (s) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 12,
        fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
        color: s.contains(WidgetState.selected) ? _primary : _muted,
      ),
    ),
    iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? _primary : _muted)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: _primary,
      shape: RoundedRectangleBorder(borderRadius: _radius),
      textStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: _primary,
      side: const BorderSide(color: _border),
      shape: RoundedRectangleBorder(borderRadius: _radius),
      textStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: _radius, borderSide: const BorderSide(color: _border)),
    enabledBorder: OutlineInputBorder(borderRadius: _radius, borderSide: const BorderSide(color: _border)),
    focusedBorder: OutlineInputBorder(borderRadius: _radius, borderSide: const BorderSide(color: _primary, width: 1.6)),
  ),
  chipTheme: ChipThemeData(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999), side: const BorderSide(color: _border)),
    backgroundColor: Colors.white,
    selectedColor: _primary.withValues(alpha: 0.12),
  ),
  dividerTheme: const DividerThemeData(color: _border, space: 1),
  dialogTheme: DialogThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
  ),
);
