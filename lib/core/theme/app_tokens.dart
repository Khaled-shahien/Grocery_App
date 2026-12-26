import 'package:flutter/material.dart';

/// Brand palette. Only [AppTheme] and [AppColorTokens] read these directly;
/// widgets use `Theme.of(context).colorScheme` or `context.colors`.
abstract final class BrandColors {
  static const green = Color(0xFF12B76A);
  static const orange = Color(0xFFE67F1E);
  static const yellow = Color(0xFFFFDB20);
}

/// Spacing and shape tokens (constant across themes).
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    this.xxs = 2,
    this.xs = 4,
    this.sm = 8,
    this.md = 12,
    this.lg = 16,
    this.xl = 24,
    this.xxl = 32,
    this.radiusSm = 8,
    this.radiusMd = 12,
    this.radiusLg = 16,
    this.radiusXl = 24,
    this.minTapTarget = 48,
    this.maxContentWidth = 720,
  });

  final double xxs;
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double radiusXl;
  final double minTapTarget;

  /// Forms and text-heavy screens are capped so tablets stay readable.
  final double maxContentWidth;

  @override
  AppSpacing copyWith() => this;

  @override
  AppSpacing lerp(AppSpacing? other, double t) => this;
}

/// Semantic colors not covered by [ColorScheme]. Every text color here meets
/// WCAG AA (4.5:1) against the theme's surface.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.price,
    required this.priceStrikethrough,
    required this.rating,
    required this.discountContainer,
    required this.onDiscountContainer,
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.peach,
    required this.leaf,
    required this.sand,
    required this.sky,
  });

  static const light = AppColorTokens(
    price: Color(0xFFB45309), // 5.0:1 on white
    priceStrikethrough: Color(0xFF6B7280), // 4.8:1 on white
    rating: Color(0xFFB45309),
    discountContainer: Color(0xFFFFE7CC),
    onDiscountContainer: Color(0xFF7C2D12),
    success: Color(0xFF067647),
    successContainer: Color(0xFFDCFCE7),
    onSuccessContainer: Color(0xFF14532D),
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFF78350F),
    shimmerBase: Color(0xFFE5E7EB),
    shimmerHighlight: Color(0xFFF9FAFB),
    peach: Color(0xFFFFE7D9),
    leaf: Color(0xFFDDF3DF),
    sand: Color(0xFFFFF0C7),
    sky: Color(0xFFDFEEFA),
  );

  static const dark = AppColorTokens(
    price: Color(0xFFFDBA74), // 9.9:1 on #121212
    priceStrikethrough: Color(0xFF9CA3AF),
    rating: Color(0xFFFCD34D),
    discountContainer: Color(0xFF7C2D12),
    onDiscountContainer: Color(0xFFFFE7CC),
    success: Color(0xFF6CE9A6),
    successContainer: Color(0xFF14532D),
    onSuccessContainer: Color(0xFFDCFCE7),
    warningContainer: Color(0xFF78350F),
    onWarningContainer: Color(0xFFFEF3C7),
    shimmerBase: Color(0xFF2A2A2A),
    shimmerHighlight: Color(0xFF3A3A3A),
    peach: Color(0xFF3D2B22),
    leaf: Color(0xFF203527),
    sand: Color(0xFF3A321C),
    sky: Color(0xFF1F303D),
  );

  final Color price;
  final Color priceStrikethrough;
  final Color rating;
  final Color discountContainer;
  final Color onDiscountContainer;
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color shimmerBase;
  final Color shimmerHighlight;

  /// Quiet backgrounds that tell the parts of the shop apart.
  final Color peach;
  final Color leaf;
  final Color sand;
  final Color sky;

  @override
  AppColorTokens copyWith() => this;

  @override
  AppColorTokens lerp(AppColorTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColorTokens(
      price: mix(price, other.price),
      priceStrikethrough: mix(priceStrikethrough, other.priceStrikethrough),
      rating: mix(rating, other.rating),
      discountContainer: mix(discountContainer, other.discountContainer),
      onDiscountContainer: mix(onDiscountContainer, other.onDiscountContainer),
      success: mix(success, other.success),
      successContainer: mix(successContainer, other.successContainer),
      onSuccessContainer: mix(onSuccessContainer, other.onSuccessContainer),
      warningContainer: mix(warningContainer, other.warningContainer),
      onWarningContainer: mix(onWarningContainer, other.onWarningContainer),
      shimmerBase: mix(shimmerBase, other.shimmerBase),
      shimmerHighlight: mix(shimmerHighlight, other.shimmerHighlight),
      peach: mix(peach, other.peach),
      leaf: mix(leaf, other.leaf),
      sand: mix(sand, other.sand),
      sky: mix(sky, other.sky),
    );
  }
}

extension ThemeTokensX on BuildContext {
  AppSpacing get spacing => Theme.of(this).extension<AppSpacing>()!;
  AppColorTokens get colors => Theme.of(this).extension<AppColorTokens>()!;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
}
