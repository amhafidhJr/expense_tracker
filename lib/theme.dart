import 'package:flutter/material.dart';

const appFont = 'Jakarta';

const gold = Color(0xFFE0B63A);
const lightYellow = Color(0xFFFFF3B0);
const yellow = Color(0xFFFFE366);
const black = Color(0xFF141414);
const grey = Color(0xFF5A584E);
const line = Color(0xFFECE9DD);
const paper = Color(0xFFFAF9F4);

const figures = [FontFeature.tabularFigures()];

const categoryIcons = <String, IconData>{
  'food': Icons.restaurant_outlined,
  'transport': Icons.directions_car_outlined,
  'bills': Icons.bolt_outlined,
  'family': Icons.group_outlined,
  'rent': Icons.home_outlined,
  'health': Icons.local_hospital_outlined,
  'other': Icons.more_horiz,
  'salary': Icons.payments_outlined,
  'work': Icons.work_outline,
  'business': Icons.storefront_outlined,
  'gift': Icons.card_giftcard,
  'tag': Icons.sell_outlined,
};

IconData iconFor(String key) => categoryIcons[key] ?? Icons.sell_outlined;

ThemeData appTheme() {
  const scheme = ColorScheme.light(
    primary: black,
    onPrimary: yellow,
    primaryContainer: lightYellow,
    onPrimaryContainer: black,
    secondary: yellow,
    onSecondary: black,
    secondaryContainer: yellow,
    onSecondaryContainer: black,
    surface: Colors.white,
    onSurface: black,
    onSurfaceVariant: grey,
    surfaceContainerHigh: Colors.white,
    surfaceContainerLow: Colors.white,
    outline: black,
    outlineVariant: line,
    surfaceTint: Colors.transparent,
  );
  OutlineInputBorder border(double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: black, width: width),
  );
  const buttonText = TextStyle(
    fontFamily: appFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: appFont,
    // Fonti hii ina nafasi ndogo kati ya maneno
    textTheme: const TextTheme(
      bodyMedium: TextStyle(wordSpacing: 1.4),
      bodyLarge: TextStyle(wordSpacing: 1.4),
    ),
    scaffoldBackgroundColor: paper,
    iconTheme: const IconThemeData(size: 20, color: black),
    listTileTheme: const ListTileThemeData(
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: black,
      ),
      iconColor: black,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      border: border(1.2),
      enabledBorder: border(1.2),
      focusedBorder: border(2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: black, iconSize: 20),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        side: const BorderSide(color: black, width: 1.2),
        textStyle: buttonText,
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: yellow,
      checkmarkColor: black,
      side: BorderSide(color: black, width: 1.2),
      shape: StadiumBorder(),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      labelStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: black,
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: black,
      selectionColor: yellow,
      selectionHandleColor: black,
    ),
  );
}

final segmentStyle = SegmentedButton.styleFrom(
  minimumSize: const Size(48, 42),
  padding: const EdgeInsets.symmetric(horizontal: 6),
  backgroundColor: Colors.white,
  foregroundColor: black,
  selectedBackgroundColor: black,
  selectedForegroundColor: yellow,
  side: const BorderSide(color: black, width: 1.2),
  textStyle: const TextStyle(
    fontFamily: appFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  ),
);
