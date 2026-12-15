import 'package:flutter/material.dart';

// Pine, Sage & Honey palette.
const plum = Color(0xFF123C33);
const plumDark = Color(0xFF0B2A24);
const ink = Color(0xFF15211D);
const lavender = Color(0xFFDCEBE3);
const muted = Color(0xFF5F6F68);
const canvas = Color(0xFFF7F5F0);
const line = Color(0xFFE7E3DA);
const lime = Color(0xFFF2B25C);
const cardColor = Colors.white;
const dangerColor = Color(0xFFA43C36);
const dangerSoft = Color(0xFFFBE5E2);
const successColor = Color(0xFF1E6B4B);
const successSoft = Color(0xFFDFF1E6);
const warningColor = Color(0xFF8A5A10);
const warningSoft = Color(0xFFFDF1D8);
const infoColor = Color(0xFF2F4D7C);
const infoSoft = Color(0xFFE6ECF8);
const railColor = Color(0xFFFBFAF7);

ThemeData buildAppTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: canvas,
  colorScheme: ColorScheme.fromSeed(
    seedColor: plum,
    primary: plum,
    onPrimary: Colors.white,
    secondary: lavender,
    onSecondary: plum,
    surface: canvas,
    onSurface: ink,
    error: dangerColor,
    onError: Colors.white,
  ),
  fontFamily: 'Manrope',
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: ink, fontSize: 15, height: 1.5),
    bodyMedium: TextStyle(color: ink, fontSize: 14, height: 1.5),
    bodySmall: TextStyle(color: muted, fontSize: 12, height: 1.5),
    titleLarge: TextStyle(
      color: ink,
      fontSize: 20,
      fontWeight: FontWeight.w800,
    ),
    titleMedium: TextStyle(
      color: ink,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    ),
    titleSmall: TextStyle(
      color: ink,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: canvas,
    foregroundColor: ink,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleTextStyle: TextStyle(
      fontFamily: 'Manrope',
      color: ink,
      fontSize: 18,
      fontWeight: FontWeight.w800,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    hintStyle: const TextStyle(color: muted, fontSize: 13),
    helperStyle: const TextStyle(color: muted, fontSize: 12, height: 1.4),
    errorStyle: const TextStyle(fontSize: 12, color: dangerColor),
    labelStyle: const TextStyle(color: muted, fontSize: 13),
    prefixIconColor: plum,
    suffixIconColor: muted,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: plum, width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: dangerColor),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: dangerColor, width: 1.6),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: plum,
      foregroundColor: Colors.white,
      minimumSize: const Size(48, 52),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: plum,
      minimumSize: const Size(48, 50),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      side: const BorderSide(color: line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: plum,
      minimumSize: const Size(48, 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  chipTheme: const ChipThemeData(
    backgroundColor: Colors.white,
    side: BorderSide(color: line),
    selectedColor: lavender,
    checkmarkColor: plum,
    labelStyle: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: ink,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
  ),
  dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: line),
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: canvas,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    titleTextStyle: const TextStyle(
      fontFamily: 'Manrope',
      color: ink,
      fontSize: 19,
      fontWeight: FontWeight.w800,
    ),
    contentTextStyle: const TextStyle(
      fontFamily: 'Manrope',
      color: muted,
      fontSize: 13,
      height: 1.55,
    ),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: canvas,
    surfaceTintColor: Colors.transparent,
    showDragHandle: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: ink,
    contentTextStyle: const TextStyle(
      fontFamily: 'Manrope',
      color: Colors.white,
      fontSize: 13,
    ),
    actionTextColor: lime,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: railColor,
    surfaceTintColor: Colors.transparent,
    indicatorColor: lavender,
    height: 68,
    elevation: 0,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: 23,
        color: states.contains(WidgetState.selected) ? plum : muted,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontFamily: 'Manrope',
        fontSize: 11,
        fontWeight: states.contains(WidgetState.selected)
            ? FontWeight.w800
            : FontWeight.w600,
        color: states.contains(WidgetState.selected) ? plum : muted,
      ),
    ),
  ),
  navigationRailTheme: const NavigationRailThemeData(
    backgroundColor: railColor,
    indicatorColor: lavender,
    selectedIconTheme: IconThemeData(color: plum, size: 23),
    unselectedIconTheme: IconThemeData(color: muted, size: 22),
    selectedLabelTextStyle: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 12,
      fontWeight: FontWeight.w800,
      color: plum,
    ),
    unselectedLabelTextStyle: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: muted,
    ),
  ),
  listTileTheme: const ListTileThemeData(
    iconColor: plum,
    textColor: ink,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(color: plum),
  datePickerTheme: const DatePickerThemeData(
    backgroundColor: canvas,
    surfaceTintColor: Colors.transparent,
  ),
  timePickerTheme: const TimePickerThemeData(backgroundColor: canvas),
);
