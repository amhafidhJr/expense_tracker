import 'package:flutter/material.dart';

const lightYellow = Color(0xFFFFF3B0);
const yellow = Color(0xFFFFE366);
const black = Color(0xFF141414);
const grey = Color(0xFF5A584E);
const line = Color(0xFFE6E3D6);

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
    fontFamily: 'Roboto',
    fontSize: 17,
    fontWeight: FontWeight.w700,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: Colors.white,
    inputDecorationTheme: InputDecorationTheme(
      border: border(1.5),
      enabledBorder: border(1.5),
      focusedBorder: border(2.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: black),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        side: const BorderSide(color: black, width: 1.5),
        textStyle: buttonText,
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: yellow,
      checkmarkColor: black,
      side: BorderSide(color: black, width: 1.5),
      shape: StadiumBorder(),
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      labelStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: black,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: black,
      contentTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 15,
        color: Colors.white,
      ),
      actionTextColor: yellow,
      behavior: SnackBarBehavior.floating,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: yellow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          color: black,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: black)),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: black,
      selectionColor: yellow,
      selectionHandleColor: black,
    ),
  );
}
