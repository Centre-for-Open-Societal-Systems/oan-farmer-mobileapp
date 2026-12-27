import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_theme.dart';

/// Shared text styles. Every style uses [AppTheme.fontFamily].
/// Subtitles, units, and other tiny or small supporting text use
/// [AppTheme.regular]. Ink follows [AppTone] so light pages stay
/// dark-on-white and dark pages stay light-on-black.
abstract final class AppText {
  static TextStyle get pageTitle => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.ink,
    fontSize: 22,
    fontWeight: AppTheme.bold,
    height: 1.2,
  );

  static TextStyle get welcome => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.ink,
    fontSize: 20,
    fontWeight: AppTheme.bold,
    height: 1.2,
  );

  static TextStyle get section => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.ink,
    fontSize: 16,
    fontWeight: AppTheme.bold,
    height: 1.25,
  );

  static TextStyle get serviceLabel => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.ink,
    fontSize: 11,
    fontWeight: AppTheme.semiBold,
    height: 1.25,
  );

  static TextStyle get listTitle => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.ink,
    fontSize: 15,
    fontWeight: AppTheme.bold,
    height: 1.25,
  );

  static TextStyle get listSubtitle => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.muted,
    fontSize: 12,
    fontWeight: AppTheme.regular,
    height: 1.3,
  );

  static TextStyle get price => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.ink,
    fontSize: 16,
    fontWeight: AppTheme.bold,
    height: 1.2,
  );

  static TextStyle get priceUnit => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.muted,
    fontSize: 11,
    fontWeight: AppTheme.regular,
    height: 1.2,
  );

  static const TextStyle priceChange = TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    fontSize: 12,
    fontWeight: AppTheme.semiBold,
    height: 1.2,
  );

  static TextStyle get meta => TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppTone.muted,
    fontSize: 11,
    fontWeight: AppTheme.regular,
    height: 1.2,
    letterSpacing: 0.4,
  );

  static const TextStyle onGreen = TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    color: AppColors.onFilled,
    fontSize: 14,
    fontWeight: AppTheme.regular,
    height: 1.3,
  );
}
