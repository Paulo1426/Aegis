import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Paleta base de la app.
class AppColors {
  // Único color de acción: botones principales, énfasis, estados activos.
  static const signalOrange = Color(0xFFFF6B35);
  // Fondo gris claro de la app.
  static const cloudMist = Color(0xFFF2F0EF);
  static const graphiteInk = Color(0xFF232629);
  static const paperWhite = Color(0xFFFFFFFF);
  static const slatePencil = Color(0xFF5C6066);
  static const ashMist = Color(0xFF989EA4);
  static const appWindow = Color(0xFFF5F5F7);
  // Borde marcado de tarjetas sobre el fondo.
  static const cloudEdge = Color(0xFFDCE5E0);
  // Verde de la marca: éxito / dispositivo conectado.
  static const verde = Color(0xFF2ECC71);
}

/// Neutros que cambian entre modo claro y oscuro. Los acentos de marca
/// (naranja, verde) siguen en [AppColors] y son iguales en los dos modos.
class Paleta extends ThemeExtension<Paleta> {
  const Paleta({
    required this.oscuro,
    required this.fondo,
    required this.superficie,
    required this.tinta,
    required this.tintaSuave,
    required this.borde,
    required this.apagado,
    required this.ventana,
    required this.vidrio,
    required this.brillo,
  });

  // Tema claro "editorial" (André Cândido): papel blanco, tinta casi negra,
  // acento oro/amarillo eléctrico muy puntual.
  static const claro = Paleta(
    oscuro: false,
    fondo: Color(0xFFFFFFFF),
    superficie: Color(0xFFFFFFFF),
    tinta: Color(0xFF111118), // Near-black ink
    tintaSuave: Color(0xFF7C7C7C), // Muted gray
    borde: Color(0xFFEAECEE), // Pale navigation edge
    apagado: Color(0xFFBDBDBD),
    ventana: Color(0xFFF7F5F1), // Warm paper
    vidrio: Color(0xFFFFFFFF),
    brillo: Color(0xFFFBBF0D), // Golden frame
  );

  // Tema oscuro "catedral" (Haleys.design): papel de bosque teñido, tinta
  // marfil, acento salvia.
  static const noche = Paleta(
    oscuro: true,
    fondo: Color(0xFF143930), // Forest paper
    superficie: Color(0xFF12332B), // Deep forest (recess)
    tinta: Color(0xFFF8F2DE), // Warm ivory
    tintaSuave: Color(0xFFBEAD89), // Old gold (metadatos)
    borde: Color(0xFF456859), // Muted sage engraving
    apagado: Color(0xFF5C6B63),
    ventana: Color(0xFF12332B),
    vidrio: Color(0xFF12332B),
    brillo: Color(0xFF5A7C6B), // Línea sage para el brillo del borde
  );

  final bool oscuro;
  final Color fondo;
  final Color superficie;
  final Color tinta;
  final Color tintaSuave;
  final Color borde;
  final Color apagado;
  final Color ventana;
  // Relleno del vidrio y luz de sus bordes.
  final Color vidrio;
  final Color brillo;

  /// Color de acento ajustado para usarlo en textos: en claro se oscurece
  /// para que lea mejor; en oscuro casi no cambia porque los acentos ya
  /// contrastan. [strength] es cuánto se mezcla hacia el color de texto en
  /// claro (menor = acento más vivo); no afecta al modo oscuro.
  Color tonoTexto(Color acento, {double strength = 0.4}) =>
      oscuro ? legible(acento) : Color.lerp(acento, tinta, strength)!;

  /// En oscuro aclara los colores muy apagados hasta que se vean sobre el
  /// fondo; en claro los deja igual.
  Color legible(Color c) {
    if (!oscuro) return c;
    var r = c;
    for (var i = 0; i < 10 && r.computeLuminance() < 0.22; i++) {
      r = Color.lerp(r, tinta, 0.12)!;
    }
    return r;
  }

  @override
  Paleta copyWith() => this;

  @override
  Paleta lerp(Paleta? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

extension PaletaDeContexto on BuildContext {
  Paleta get paleta => Theme.of(this).extension<Paleta>() ?? Paleta.claro;
}

const radioVidrio = 16.0;

ThemeData buildAppTheme({bool oscuro = false}) {
  final p = oscuro ? Paleta.noche : Paleta.claro;
  final scheme = ColorScheme(
    brightness: oscuro ? Brightness.dark : Brightness.light,
    primary: p.tinta,
    onPrimary: p.superficie,
    primaryContainer: p.fondo,
    onPrimaryContainer: p.tinta,
    secondary: AppColors.signalOrange,
    onSecondary: AppColors.paperWhite,
    secondaryContainer: p.fondo,
    onSecondaryContainer: p.tinta,
    surface: p.fondo,
    onSurface: p.tinta,
    onSurfaceVariant: p.tintaSuave,
    surfaceContainerLowest: p.superficie,
    surfaceContainerLow: p.superficie,
    surfaceContainer: p.superficie,
    surfaceContainerHigh: p.superficie,
    surfaceContainerHighest: p.ventana,
    outline: p.apagado,
    outlineVariant: p.borde,
    error: const Color(0xFFD92D20),
    onError: AppColors.paperWhite,
  );

  final control = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(6),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: p.borde),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    extensions: [p],
    scaffoldBackgroundColor: p.fondo,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.fondo,
      foregroundColor: p.tinta,
      systemOverlayStyle: oscuro
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: p.superficie.withValues(alpha: 0.82),
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: const Color(0x330F2234),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioVidrio),
        side: BorderSide(color: p.borde, width: 1.2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.signalOrange,
        foregroundColor: AppColors.paperWhite,
        disabledBackgroundColor: p.borde,
        disabledForegroundColor: p.tintaSuave,
        shape: control,
        padding: buttonPadding,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: p.superficie.withValues(alpha: 0.75),
        foregroundColor: p.tinta,
        side: BorderSide(color: p.borde, width: 1.2),
        shape: control,
        padding: buttonPadding,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.tinta, shape: control),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(shape: control),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.superficie.withValues(alpha: 0.85),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.signalOrange, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.fondo,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.superficie,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: const Color(0x330F2234),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioVidrio),
        side: BorderSide(color: p.borde),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.borde),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.signalOrange,
      linearTrackColor: p.borde,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.tinta,
      shape: control,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
