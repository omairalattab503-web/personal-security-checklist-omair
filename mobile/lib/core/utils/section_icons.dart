import 'package:flutter/material.dart';

/// Maps NEXARYX checklist icon names (from personal-security-checklist.yml) to Material icons.
IconData sectionIconData(String iconName) {
  return switch (iconName.toLowerCase()) {
    'password' => Icons.key_rounded,
    'browser' => Icons.public_rounded,
    'email' => Icons.mail_outline_rounded,
    'messaging' => Icons.forum_outlined,
    'social' => Icons.share_outlined,
    'network' => Icons.wifi_rounded,
    'mobile' => Icons.smartphone_rounded,
    'computer' => Icons.desktop_windows_outlined,
    'home' => Icons.home_outlined,
    'finance' => Icons.account_balance_wallet_outlined,
    'human' => Icons.verified_user_outlined,
    'physical' => Icons.lock_outline_rounded,
    _ => Icons.shield_outlined,
  };
}
