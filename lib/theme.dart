import 'package:flutter/material.dart';

class TrinzColors {
  static const Color purple = Color(0xFF4B2A8C);
  static const Color darkBlue = Color(0xFF0B1F4B);
  static const Color gold = Color(0xFFD4AF37);
  static const Color white = Color(0xFFFFFFFF);
}

const BorderRadius _radius = BorderRadius.all(Radius.circular(12));

ThemeData buildTrinzTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: TrinzColors.purple,
    primary: TrinzColors.purple,
    onPrimary: TrinzColors.white,
    secondary: TrinzColors.gold,
    surface: TrinzColors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: TrinzColors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: TrinzColors.darkBlue,
      foregroundColor: TrinzColors.white,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: _radius),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TrinzColors.purple,
        foregroundColor: TrinzColors.white,
        minimumSize: const Size.fromHeight(52),
        shape: const RoundedRectangleBorder(borderRadius: _radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: TrinzColors.purple,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: TrinzColors.purple),
        shape: const RoundedRectangleBorder(borderRadius: _radius),
      ),
    ),
  );
}