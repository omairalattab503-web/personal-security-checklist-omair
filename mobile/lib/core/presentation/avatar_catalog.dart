import 'package:flutter/material.dart';

import '../theme/nexaryx_colors.dart';
import '../widgets/nexaryx_logo.dart';
import 'visual_presentation_resolver.dart';

/// Bundled non-portrait illustrated cybersecurity avatar preset.
///
/// NOTE: Recognizable personal portraits are intentionally NOT offered as
/// user avatars; presets stay strictly within `<= 40` char ASCII IDs matching
/// the existing `firestore.rules` `avatarPresetId` validation.
class AvatarPreset {
  const AvatarPreset({
    required this.id,
    required this.icon,
    required this.gradient,
    required this.labelAr,
    required this.labelEn,
    this.assetPath,
  });

  final String id;
  final IconData icon;
  final List<Color> gradient;
  final String labelAr;
  final String labelEn;
  final String? assetPath;

  String label(bool isAr) => isAr ? labelAr : labelEn;
}

class AvatarCatalog {
  const AvatarCatalog._();

  static const List<AvatarPreset> presets = [
    AvatarPreset(
      id: 'guardian_shield',
      icon: Icons.shield_rounded,
      gradient: [Color(0xFF4F5BD5), Color(0xFF38BDF8)],
      labelAr: 'درع الحارس',
      labelEn: 'Guardian Shield',
    ),
    AvatarPreset(
      id: 'cyber_orbit',
      icon: Icons.public_rounded,
      gradient: [Color(0xFF0EA5E9), Color(0xFF14B8A6)],
      labelAr: 'المدار السيبراني',
      labelEn: 'Cyber Orbit',
    ),
    AvatarPreset(
      id: 'neon_prism',
      icon: Icons.hexagon_rounded,
      gradient: [Color(0xFF962FBF), Color(0xFFD62976)],
      labelAr: 'المنشور النيوني',
      labelEn: 'Neon Prism',
    ),
    AvatarPreset(
      id: 'aurora_crest',
      icon: Icons.auto_awesome_rounded,
      gradient: [Color(0xFFFA7E1E), Color(0xFFD62976)],
      labelAr: 'شعار الشفق',
      labelEn: 'Aurora Crest',
    ),
    AvatarPreset(
      id: 'cyberelle_spark',
      icon: Icons.verified_user_rounded,
      gradient: [Color(0xFFD62976), Color(0xFF962FBF)],
      labelAr: 'شرارة سايبر إيل',
      labelEn: 'CYBERELLE Spark',
      assetPath: VisualPresentationResolver.commonIconPortraitAsset,
    ),
    AvatarPreset(
      id: 'vault_key',
      icon: Icons.vpn_key_rounded,
      gradient: [Color(0xFFD97706), Color(0xFFF59E0B)],
      labelAr: 'مفتاح الخزنة',
      labelEn: 'Vault Key',
    ),
    AvatarPreset(
      id: 'compass_star',
      icon: Icons.explore_rounded,
      gradient: [Color(0xFF10B981), Color(0xFF059669)],
      labelAr: 'بوصلة الوعي',
      labelEn: 'Awareness Compass',
    ),
    AvatarPreset(
      id: 'matrix_hex',
      icon: Icons.memory_rounded,
      gradient: [Color(0xFF22C55E), Color(0xFF0EA5E9)],
      labelAr: 'مصفوفة الحماية',
      labelEn: 'Matrix Hex',
    ),
  ];

  static AvatarPreset? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final preset in presets) {
      if (preset.id == id) return preset;
    }
    return null;
  }

  static bool isValidId(String? id) => byId(id) != null;
}

/// Circular avatar badge rendering a selected [AvatarPreset] or falling back
/// cleanly to the official [NexaryxLogo] mark.
class CyberelleAvatarBadge extends StatelessWidget {
  const CyberelleAvatarBadge({
    super.key,
    this.avatarPresetId,
    this.radius = 22,
    this.showBrandRing = true,
  });

  final String? avatarPresetId;
  final double radius;
  final bool showBrandRing;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final preset = AvatarCatalog.byId(avatarPresetId);
    final ringColors = preset?.gradient ?? p.brandGradient;

    final inner = preset == null
        ? CircleAvatar(
            radius: radius,
            backgroundColor: p.panel,
            child: NexaryxLogo(
              size: radius * 1.18,
              variant: NexaryxLogoVariant.standalone,
            ),
          )
        : preset.assetPath != null
            ? ClipOval(
                child: SizedBox(
                  width: radius * 2,
                  height: radius * 2,
                  child: Image.asset(
                    preset.assetPath!,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.0, -0.25),
                    cacheWidth: (radius * 4).round().clamp(96, 256),
                    errorBuilder: (_, __, ___) => DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: preset.gradient),
                      ),
                      child: Icon(
                        preset.icon,
                        size: radius * 0.96,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              )
            : Container(
                width: radius * 2,
                height: radius * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: preset.gradient,
                  ),
                ),
                child: Icon(
                  preset.icon,
                  size: radius * 0.96,
                  color: Colors.white,
                ),
              );

    if (!showBrandRing) return inner;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: ringColors),
      ),
      child: inner,
    );
  }
}
