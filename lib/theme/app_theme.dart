
import 'package:material_ui/material_ui.dart';

// Application Colors
class AppColors {
  static const primary = Color(0xFF526B48);
  static const secondary = Color(0xFFA8B99A);
  static const background = Color(0xFFF5F0E6);
  static const accent = Color(0xFFC18C65);
  static const text = Color(0xFF30382D);
  static const surface = Color(0xFFFFFFFF);
  static const selected = Color(0xFFDDE7D6);
  static const unselected = Color(0xFF777D73);
}

// Sizes and Spacing
class AppSizes {
  static const double screenPadding = 16;
  static const double sectionSpacing = 24;
  static const double cardSpacing = 12;
  static const double buttonHeight = 48;
  static const double buttonRadius = 12;
  static const double cardRadius = 16;
  static const double dialogRadius = 24;
  static const double iconSize = 24;
  static const double progressHeight = 12;
}

// Application Icons
class AppIcons {
  static const home = Icons.home_rounded;
  static const matcher = Icons.eco_rounded;
  static const projects = Icons.grid_view_rounded;
  static const myProjects = Icons.folder_special_rounded;
  static const favorite = Icons.favorite_rounded;
  static const favoriteOutline = Icons.favorite_border_rounded;
  static const recycling = Icons.recycling_rounded;
  static const reuse = Icons.autorenew_rounded;
  static const crafts = Icons.palette_rounded;
  static const impact = Icons.park_rounded;
  static const time = Icons.schedule_rounded;
  static const completed = Icons.check_circle_rounded;
  static const inProgress = Icons.pending_rounded;
  static const tutorial = Icons.play_circle_rounded;
  static const greenPoints = Icons.stars_rounded;
  static const back = Icons.arrow_back_rounded;
  static const add = Icons.add_rounded;
  static const remove = Icons.remove_rounded;
}

// Application Theme
class AppTheme {
  static ThemeData lightTheme({bool isArabic = false}) {
    final fontFamily = isArabic ? 'Tajawal' : 'Poppins';

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      fontFamilyFallback: [
        isArabic ? 'Poppins' : 'Tajawal',
      ],
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        tertiary: AppColors.accent,
        surface: AppColors.surface,
        onPrimary: Colors.white,
        onSurface: AppColors.text,
        onSecondary: AppColors.text,
        onTertiary: AppColors.text,
      ),
    );

    final semiBold = isArabic
        ? FontWeight.w700
        : FontWeight.w600;

    return base.copyWith(
      // Typography
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ).copyWith(
        headlineLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        titleLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 22,
          fontWeight: semiBold,
          color: AppColors.text,
        ),
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: semiBold,
          color: AppColors.text,
        ),
        bodyMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.text,
        ),
        bodySmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.text,
        ),
      ),

      // App Bar
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: true,
      ),

      // Primary Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSizes.buttonRadius,
            ),
          ),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: semiBold,
          ),
        ),
      ),

      // Filled Buttons
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSizes.buttonRadius,
            ),
          ),
        ),
      ),

      // Secondary Buttons
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          side: const BorderSide(color: AppColors.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSizes.buttonRadius,
            ),
          ),
        ),
      ),

      // Text Buttons
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
        ),
      ),

      // Cards
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.cardRadius,
          ),
        ),
      ),

      // Dialogs
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.dialogRadius,
          ),
        ),
      ),

      // Bottom Navigation Bar
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.selected,
        elevation: 0,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: AppSizes.iconSize,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.unselected,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? semiBold
                : FontWeight.w400,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.unselected,
          ),
        ),
      ),

      // Icons
      iconTheme: const IconThemeData(
        color: AppColors.primary,
        size: AppSizes.iconSize,
      ),

      // Input Fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.buttonRadius,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.buttonRadius,
          ),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 2,
          ),
        ),
      ),

      // Green Progress Bar
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.selected,
        linearMinHeight: AppSizes.progressHeight,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // YouTube Tutorial Button
  static final ButtonStyle tutorialButton =
      ElevatedButton.styleFrom(
    backgroundColor: AppColors.text,
    foregroundColor: Colors.white,
    minimumSize: const Size(0, AppSizes.buttonHeight),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        AppSizes.buttonRadius,
      ),
    ),
  );
}
