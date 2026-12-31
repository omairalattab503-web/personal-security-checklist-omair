import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/nexaryx_colors.dart';
import 'basirah_models.dart';

/// Maps [BasirahConnectionState] to its localized copy, icon, and brand color.
(String label, IconData icon, Color color) basirahConnectionVisual(
  BasirahConnectionState state,
  AppStrings s,
  NexaryxPalette p,
) {
  return switch (state) {
    BasirahConnectionState.idle => (
        s.basirahStateIdle,
        Icons.key_outlined,
        p.sub,
      ),
    BasirahConnectionState.connecting => (
        s.basirahStateConnecting,
        Icons.sync_rounded,
        p.info,
      ),
    BasirahConnectionState.verifyingKey => (
        s.basirahStateVerifyingKey,
        Icons.verified_outlined,
        p.info,
      ),
    BasirahConnectionState.modelsDiscovered => (
        s.basirahStateModelsDiscovered,
        Icons.hub_outlined,
        p.gold,
      ),
    BasirahConnectionState.connected => (
        s.basirahStateConnected,
        Icons.check_circle_rounded,
        p.essential,
      ),
    BasirahConnectionState.emptyKey => (
        s.basirahStateEmptyKey,
        Icons.warning_amber_rounded,
        p.orange,
      ),
    BasirahConnectionState.invalidApiKey => (
        s.basirahStateInvalidKey,
        Icons.error_outline_rounded,
        p.advanced,
      ),
    BasirahConnectionState.networkError => (
        s.basirahStateNetworkError,
        Icons.wifi_off_rounded,
        p.advanced,
      ),
    BasirahConnectionState.modelUnavailable => (
        s.basirahStateModelUnavailable,
        Icons.model_training_outlined,
        p.advanced,
      ),
    BasirahConnectionState.rateLimited => (
        s.basirahStateRateLimited,
        Icons.speed_rounded,
        p.orange,
      ),
    BasirahConnectionState.quotaExceeded => (
        s.basirahStateQuotaExceeded,
        Icons.data_usage_rounded,
        p.advanced,
      ),
    BasirahConnectionState.blockedResponse => (
        s.basirahStateBlockedResponse,
        Icons.block_rounded,
        p.orange,
      ),
  };
}
