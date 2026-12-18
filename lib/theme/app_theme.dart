import 'package:flutter/material.dart';

/// Colores de la marca (13-dic): amarillo #F8EC34, azul #0F1037 y blanco. Cualquier superficie de marca del app sale de acá.
class AppTheme {
  /// Amarillo corporativo. Es claro: encima va texto o ícono AZUL, nunca blanco; y no se usa como color de letra sobre blanco.
  ///
  /// No confundir con los amarillos semanticos (`Colors.amber` para estados pendientes, dorado para estrellas de calificacion):
  /// esos comunican otra cosa y no siguen a la marca.
  static const Color primary = Color(0xFFF8EC34);

  /// Amarillo más claro, solo para el inicio de los degradados amarillos.
  static const Color primaryClaro = Color(0xFFFCF578);

  /// Azul corporativo: textos, botones oscuros y tarjetas oscuras.
  static const Color navy = Color(0xFF0F1037);

  /// Segundo tono para los degradados sobre el azul.
  static const Color navyClaro = Color(0xFF252766);

  /// Alias historico de [primary]. Se mantiene para no romper las pantallas
  /// que ya lo referencian; ambos son el mismo color.
  static const Color brandYellow = primary;
  static const Color btnColor = Color.fromRGBO(122, 161, 140, 1);
  static const Color secondary = navy;
  static const Color title = Color.fromARGB(255, 0, 148, 94);
  static const Color bgContacto = Color.fromRGBO(0, 148, 94, 1);
  static const Color bg = Colors.white;

  /// Lo que no fija color propio (indicadores de carga, botones de texto, interruptores, cursor, diálogos) sale de este esquema.
  static final ThemeData lightTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: navy).copyWith(
      primary: navy,
      onPrimary: Colors.white,
      secondary: primary,
      onSecondary: navy,
      surface: Colors.white,
      onSurface: navy,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: const Color(0xFFF1F2F6),
    ),
    primaryColor: navy,
    scaffoldBackgroundColor: bg,
    appBarTheme: const AppBarTheme(backgroundColor: bg, elevation: 0),
  );
}
