import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary brand — deep teal/blue
  static const primary = Color(0xFF1565C0);
  static const primaryLight = Color(0xFF42A5F5);
  static const primaryContainer = Color(0xFFE3F2FD);

  // Secondary — amber/gold accent
  static const secondary = Color(0xFFF57F17);
  static const secondaryLight = Color(0xFFFFCA28);
  static const secondaryContainer = Color(0xFFFFF8E1);

  // Semantic colors
  static const success = Color(0xFF2E7D32);
  static const successLight = Color(0xFF66BB6A);
  static const successContainer = Color(0xFFE8F5E9);

  static const warning = Color(0xFFE65100);
  static const warningLight = Color(0xFFFFA726);
  static const warningContainer = Color(0xFFFFF3E0);

  static const error = Color(0xFFC62828);
  static const errorLight = Color(0xFFEF5350);
  static const errorContainer = Color(0xFFFFEBEE);

  static const info = Color(0xFF01579B);
  static const infoLight = Color(0xFF29B6F6);
  static const infoContainer = Color(0xFFE1F5FE);

  // Neutrals — light
  static const background = Color(0xFFF5F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const inputFill = Color(0xFFF8F9FC);
  static const border = Color(0xFFE4E7EC);
  static const textPrimary = Color(0xFF101828);
  static const textSecondary = Color(0xFF475467);
  static const textHint = Color(0xFF98A2B3);

  // Neutrals — dark
  static const backgroundDark = Color(0xFF0F1117);
  static const surfaceDark = Color(0xFF1C1E26);
  static const inputFillDark = Color(0xFF252833);
  static const borderDark = Color(0xFF2E3140);

  // Status badge colors
  static const statusPaid = successContainer;
  static const statusPaidText = success;
  static const statusPending = warningContainer;
  static const statusPendingText = warning;
  static const statusOverdue = errorContainer;
  static const statusOverdueText = error;
  static const statusPartial = infoContainer;
  static const statusPartialText = info;

  // Subscription plan colors
  static const planBasic = Color(0xFF546E7A);
  static const planPro = primary;
  static const planEnterprise = Color(0xFF0D47A1);
}
