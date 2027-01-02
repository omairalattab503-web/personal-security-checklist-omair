import '../../features/notifications/notification_controller.dart';
import '../../features/publishing/dynamic_posts_controller.dart';
import '../../features/publishing/publishing_models.dart';

/// Unified operational status of a CYBERELLE platform service.
///
/// Always reflects actual runtime availability—never hardcodes Spark-only
/// assumptions and never replaces server/rules authorization checks.
enum ServiceAvailability {
  available,
  temporarilyUnavailable,
  awaitingConfiguration,
  offline,
  failed,
}

enum CyberelleService {
  offlineLibrary,
  basirahAi,
  cyberGuardian,
  firebaseAuth,
  cloudSync,
  publicPosts,
  pushNotifications,
  privateMedia,
}

class ServiceCapabilityEntry {
  const ServiceCapabilityEntry({
    required this.service,
    required this.status,
    this.requiresProductionActivation = false,
  });

  final CyberelleService service;
  final ServiceAvailability status;
  final bool requiresProductionActivation;

  bool get isOperational => status == ServiceAvailability.available;
}

/// Centralized service-capability evaluator shared by diagnostics, settings,
/// and graceful empty/unavailable UI states.
class ServiceCapabilityRegistry {
  const ServiceCapabilityRegistry(this.entries);

  final Map<CyberelleService, ServiceCapabilityEntry> entries;

  ServiceCapabilityEntry operator [](CyberelleService service) =>
      entries[service] ??
      ServiceCapabilityEntry(
        service: service,
        status: ServiceAvailability.awaitingConfiguration,
      );

  static ServiceCapabilityRegistry evaluate({
    required bool firebaseReady,
    required bool authConfigured,
    required bool hasSignedInUser,
    required bool syncEnabled,
    required bool basirahConfigured,
    required bool biometricAvailable,
    required bool postsGatewayAvailable,
    required PostsLoadStatus postsStatus,
    PublishingFailure? postsError,
    required bool pushGatewayAvailable,
    required bool inboxGatewayAvailable,
    required NotificationInboxStatus inboxStatus,
    required bool privateMediaConfigured,
  }) {
    final publicPostsStatus = switch (postsGatewayAvailable) {
      false => ServiceAvailability.awaitingConfiguration,
      true when postsStatus == PostsLoadStatus.offline =>
        ServiceAvailability.offline,
      true when postsError == PublishingFailure.permissionDenied ||
              postsError == PublishingFailure.sessionExpired ||
              postsError == PublishingFailure.indexMissing =>
        ServiceAvailability.temporarilyUnavailable,
      true when postsStatus == PostsLoadStatus.error =>
        ServiceAvailability.failed,
      _ => ServiceAvailability.available,
    };

    final notifStatus = (!pushGatewayAvailable && !inboxGatewayAvailable)
        ? ServiceAvailability.awaitingConfiguration
        : switch (inboxStatus) {
            NotificationInboxStatus.offline => ServiceAvailability.offline,
            NotificationInboxStatus.error =>
              ServiceAvailability.temporarilyUnavailable,
            _ => ServiceAvailability.available,
          };

    final cloudSyncStatus = !firebaseReady
        ? ServiceAvailability.offline
        : (!hasSignedInUser || !syncEnabled)
            ? ServiceAvailability.awaitingConfiguration
            : ServiceAvailability.available;

    final map = <CyberelleService, ServiceCapabilityEntry>{
      CyberelleService.offlineLibrary: const ServiceCapabilityEntry(
        service: CyberelleService.offlineLibrary,
        status: ServiceAvailability.available,
      ),
      CyberelleService.basirahAi: ServiceCapabilityEntry(
        service: CyberelleService.basirahAi,
        status: basirahConfigured
            ? ServiceAvailability.available
            : ServiceAvailability.awaitingConfiguration,
      ),
      CyberelleService.cyberGuardian: ServiceCapabilityEntry(
        service: CyberelleService.cyberGuardian,
        status: biometricAvailable
            ? ServiceAvailability.available
            : ServiceAvailability.temporarilyUnavailable,
      ),
      CyberelleService.firebaseAuth: ServiceCapabilityEntry(
        service: CyberelleService.firebaseAuth,
        status: (firebaseReady && authConfigured)
            ? ServiceAvailability.available
            : ServiceAvailability.awaitingConfiguration,
      ),
      CyberelleService.cloudSync: ServiceCapabilityEntry(
        service: CyberelleService.cloudSync,
        status: cloudSyncStatus,
      ),
      CyberelleService.publicPosts: ServiceCapabilityEntry(
        service: CyberelleService.publicPosts,
        status: publicPostsStatus,
        requiresProductionActivation: !postsGatewayAvailable,
      ),
      CyberelleService.pushNotifications: ServiceCapabilityEntry(
        service: CyberelleService.pushNotifications,
        status: notifStatus,
        requiresProductionActivation: !pushGatewayAvailable,
      ),
      CyberelleService.privateMedia: ServiceCapabilityEntry(
        service: CyberelleService.privateMedia,
        status: privateMediaConfigured
            ? ServiceAvailability.available
            : ServiceAvailability.awaitingConfiguration,
        requiresProductionActivation: true,
      ),
    };

    return ServiceCapabilityRegistry(Map.unmodifiable(map));
  }
}
