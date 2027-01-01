import '../../features/protection/protection_models.dart';

/// Strongly typed registry of all 49 approved CYBERELLE visual artworks
/// imported into `assets/images/cyberelle/`.
///
/// NOTE: The reference contact sheet and archival master PNG are
/// intentionally excluded from runtime assets.
class CyberelleAssets {
  const CyberelleAssets._();

  // Splash (1)
  static const String splashMobile = 'assets/images/cyberelle/splash/cyberelle_mobile.webp';

  // Mascot (1)
  static const String mascotPortrait = 'assets/images/cyberelle/mascot/cyberelle.webp';

  // Onboarding (3)
  static const String onboardingPrivacy = 'assets/images/cyberelle/onboarding/privacy.webp';
  static const String onboardingScamAwareness = 'assets/images/cyberelle/onboarding/scam_awareness.webp';
  static const String onboardingEmpowerment = 'assets/images/cyberelle/onboarding/empowerment.webp';

  // Learning Pathways (6)
  static const String learningFundamentals = 'assets/images/cyberelle/learning/fundamentals.webp';
  static const String learningAccountPrivacy = 'assets/images/cyberelle/learning/account-privacy.webp';
  static const String learningSocialMedia = 'assets/images/cyberelle/learning/social-media.webp';
  static const String learningPhishingScams = 'assets/images/cyberelle/learning/phishing-scams.webp';
  static const String learningSafeCommunication = 'assets/images/cyberelle/learning/safe-communication.webp';
  static const String learningAdvancedAwareness = 'assets/images/cyberelle/learning/advanced-awareness.webp';

  static String learningPath(String id) => switch (id) {
        'fundamentals' => learningFundamentals,
        'account-privacy' => learningAccountPrivacy,
        'social-media' => learningSocialMedia,
        'phishing-scams' => learningPhishingScams,
        'safe-communication' => learningSafeCommunication,
        'advanced-awareness' => learningAdvancedAwareness,
        _ => learningFundamentals,
      };

  // Real-World Cybersecurity Stories (9)
  static const String storyRsa2011 = 'assets/images/cyberelle/stories/rsa-2011-spear-phishing.webp';
  static const String storyTwitter2020 = 'assets/images/cyberelle/stories/twitter-2020-vishing.webp';
  static const String storyTwilio2022 = 'assets/images/cyberelle/stories/twilio-2022-smishing.webp';
  static const String storyUber2022 = 'assets/images/cyberelle/stories/uber-2022-mfa-fatigue.webp';
  static const String storyCaesars2023 = 'assets/images/cyberelle/stories/caesars-2023-vendor-social-engineering.webp';
  static const String storyArup2024 = 'assets/images/cyberelle/stories/arup-2024-deepfake-fraud.webp';
  static const String storyAiVoice2019 = 'assets/images/cyberelle/stories/ai-voice-cloning-2019.webp';
  static const String storyFerrari2024 = 'assets/images/cyberelle/stories/ferrari-2024-voice-attempt.webp';
  static const String storyWpp2024 = 'assets/images/cyberelle/stories/wpp-2024-deepfake-attempt.webp';

  static String story(String id) => 'assets/images/cyberelle/stories/$id.webp';

  // Protection Center (8)
  static const String protectionAccountSecurity = 'assets/images/cyberelle/protection/account_security.webp';
  static const String protectionBackupRecovery = 'assets/images/cyberelle/protection/backup_recovery.webp';
  static const String protectionDigitalIdentity = 'assets/images/cyberelle/protection/digital_identity.webp';
  static const String protectionIncidentResponse = 'assets/images/cyberelle/protection/incident_response.webp';
  static const String protectionPersonalPrivacy = 'assets/images/cyberelle/protection/personal_privacy.webp';
  static const String protectionSafeCommunication = 'assets/images/cyberelle/protection/safe_communication.webp';
  static const String protectionSmartphoneProtection = 'assets/images/cyberelle/protection/smartphone_protection.webp';
  static const String protectionSocialMediaSafety = 'assets/images/cyberelle/protection/social_media_safety.webp';

  static String protectionCategory(ProtectionCategoryId id) => switch (id) {
        ProtectionCategoryId.accountSecurity => protectionAccountSecurity,
        ProtectionCategoryId.deviceProtection => protectionSmartphoneProtection,
        ProtectionCategoryId.privacyProtection => protectionPersonalPrivacy,
        ProtectionCategoryId.socialMediaSafety => protectionSocialMediaSafety,
        ProtectionCategoryId.backupRecovery => protectionBackupRecovery,
        ProtectionCategoryId.safeCommunication => protectionSafeCommunication,
      };

  // Cyber SOS (6)
  static const String sosBlackmailExtortion = 'assets/images/cyberelle/cyber_sos/blackmail_extortion.webp';
  static const String sosHackedAccounts = 'assets/images/cyberelle/cyber_sos/hacked_accounts.webp';
  static const String sosHarassmentStalking = 'assets/images/cyberelle/cyber_sos/harassment_stalking.webp';
  static const String sosImpersonationIdentity = 'assets/images/cyberelle/cyber_sos/impersonation_identity.webp';
  static const String sosLostStolenDevice = 'assets/images/cyberelle/cyber_sos/lost_stolen_device.webp';
  static const String sosPhishingFraud = 'assets/images/cyberelle/cyber_sos/phishing_fraud.webp';

  static String cyberSos(String id) => switch (id) {
        'hacked_accounts' => sosHackedAccounts,
        'blackmail_extortion' => sosBlackmailExtortion,
        'impersonation_identity' => sosImpersonationIdentity,
        'harassment_stalking' => sosHarassmentStalking,
        'phishing_fraud' => sosPhishingFraud,
        'lost_stolen_device' => sosLostStolenDevice,
        _ => sosHackedAccounts,
      };

  // Achievements & Progression (8)
  static const String achievementUnlocked = 'assets/images/cyberelle/achievements/achievement_unlocked.webp';
  static const String achievementDailyChallenge = 'assets/images/cyberelle/achievements/daily_challenge.webp';
  static const String achievementDigitalSafetyImprovement = 'assets/images/cyberelle/achievements/digital_safety_improvement.webp';
  static const String achievementFirstLesson = 'assets/images/cyberelle/achievements/first_lesson.webp';
  static const String achievementLearningMilestone = 'assets/images/cyberelle/achievements/learning_milestone.webp';
  static const String achievementLearningProgress = 'assets/images/cyberelle/achievements/learning_progress.webp';
  static const String achievementLevelUnlocked = 'assets/images/cyberelle/achievements/level_unlocked.webp';
  static const String achievementPathwayComplete = 'assets/images/cyberelle/achievements/pathway_complete.webp';

  static String achievementBadge(String id) => switch (id) {
        'first_step' => achievementFirstLesson,
        'curious_learner' => achievementLearningProgress,
        'knowledge_seeker' => achievementLearningMilestone,
        'dedicated_learner' => achievementDigitalSafetyImprovement,
        'first_challenge' => achievementDailyChallenge,
        'challenge_master' => achievementUnlocked,
        'first_journey' => achievementPathwayComplete,
        'journey_explorer' => achievementLevelUnlocked,
        _ => achievementUnlocked,
      };

  // Empty States (7)
  static const String emptyChecklistComplete = 'assets/images/cyberelle/empty_states/checklist_complete.webp';
  static const String emptyNoAchievements = 'assets/images/cyberelle/empty_states/no_achievements.webp';
  static const String emptyNoLearningProgress = 'assets/images/cyberelle/empty_states/no_learning_progress.webp';
  static const String emptyNoRecentActivity = 'assets/images/cyberelle/empty_states/no_recent_activity.webp';
  static const String emptyNoRecommendations = 'assets/images/cyberelle/empty_states/no_recommendations.webp';
  static const String emptyNoSearchResults = 'assets/images/cyberelle/empty_states/no_search_results.webp';
  static const String emptyPathwayNotStarted = 'assets/images/cyberelle/empty_states/pathway_not_started.webp';

  /// All 49 curated production assets integrated into the app bundle.
  static const List<String> allCuratedAssets = [
    splashMobile,
    mascotPortrait,
    onboardingPrivacy,
    onboardingScamAwareness,
    onboardingEmpowerment,
    learningFundamentals,
    learningAccountPrivacy,
    learningSocialMedia,
    learningPhishingScams,
    learningSafeCommunication,
    learningAdvancedAwareness,
    storyRsa2011,
    storyTwitter2020,
    storyTwilio2022,
    storyUber2022,
    storyCaesars2023,
    storyArup2024,
    storyAiVoice2019,
    storyFerrari2024,
    storyWpp2024,
    protectionAccountSecurity,
    protectionBackupRecovery,
    protectionDigitalIdentity,
    protectionIncidentResponse,
    protectionPersonalPrivacy,
    protectionSafeCommunication,
    protectionSmartphoneProtection,
    protectionSocialMediaSafety,
    sosBlackmailExtortion,
    sosHackedAccounts,
    sosHarassmentStalking,
    sosImpersonationIdentity,
    sosLostStolenDevice,
    sosPhishingFraud,
    achievementUnlocked,
    achievementDailyChallenge,
    achievementDigitalSafetyImprovement,
    achievementFirstLesson,
    achievementLearningMilestone,
    achievementLearningProgress,
    achievementLevelUnlocked,
    achievementPathwayComplete,
    emptyChecklistComplete,
    emptyNoAchievements,
    emptyNoLearningProgress,
    emptyNoRecentActivity,
    emptyNoRecommendations,
    emptyNoSearchResults,
    emptyPathwayNotStarted,
  ];

  // Phase 03 Youth Personalization Portraits (2 optimized, metadata-stripped WebP assets)
  // Original brand heritage (`allCuratedAssets`) remains untouched above.
  static const String youthPortraitHero =
      'assets/images/personalization/youth/youth_portrait_hero.webp';
  static const String youthWideHero =
      'assets/images/personalization/youth/youth_wide_hero.webp';

  static const List<String> personalizationAssets = [
    youthPortraitHero,
    youthWideHero,
  ];
}
