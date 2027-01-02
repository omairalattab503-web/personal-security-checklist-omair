import { getMessaging } from 'firebase-admin/messaging';
import type { NotificationTopic } from '../types/models';

export interface FcmTopicPayload {
  topic: NotificationTopic;
  title: string;
  body: string;
  data: Record<string, string>;
}

export interface FcmTopicResult {
  topic: NotificationTopic;
  outcome: 'accepted' | 'transient_failure' | 'permanent_failure' | 'ambiguous';
  messageId: string | null;
  errorCode: string | null;
  errorMessage: string | null;
}

export interface FcmTransport {
  sendToTopic(payload: FcmTopicPayload): Promise<FcmTopicResult>;
}

const TRANSIENT_CODES = new Set([
  'messaging/server-unavailable',
  'messaging/internal-error',
  'messaging/quota-exceeded',
]);

/**
 * Production FCM HTTP v1 transport using Firebase Admin SDK.
 * Only ever invoked in Cloud Functions v2 (never client-side).
 */
export class FirebaseAdminFcmTransport implements FcmTransport {
  async sendToTopic(payload: FcmTopicPayload): Promise<FcmTopicResult> {
    try {
      const messageId = await getMessaging().send({
        topic: payload.topic,
        notification: {
          title: payload.title,
          body: payload.body,
        },
        data: payload.data,
        android: {
          priority:
            payload.data.type === 'security_alert' ? 'high' : 'normal',
          notification: {
            channelId:
              payload.data.type === 'security_alert'
                ? 'cyberelle_alerts'
                : 'cyberelle_updates',
          },
        },
        apns: {
          headers: {
            'apns-priority':
              payload.data.type === 'security_alert' ? '10' : '5',
          },
          payload: {
            aps: {
              sound: 'default',
            },
          },
        },
      });
      return {
        topic: payload.topic,
        outcome: 'accepted',
        messageId,
        errorCode: null,
        errorMessage: null,
      };
    } catch (err) {
      const code =
        typeof (err as { code?: unknown })?.code === 'string'
          ? (err as { code: string }).code
          : 'messaging/unknown';
      const msg =
        err instanceof Error ? err.message.slice(0, 180) : 'FCM send error';
      if (code === 'messaging/unknown') {
        return {
          topic: payload.topic,
          outcome: 'ambiguous',
          messageId: null,
          errorCode: code,
          errorMessage: msg,
        };
      }
      return {
        topic: payload.topic,
        outcome: TRANSIENT_CODES.has(code)
          ? 'transient_failure'
          : 'permanent_failure',
        messageId: null,
        errorCode: code,
        errorMessage: msg,
      };
    }
  }
}

export type MockFcmOutcome =
  | 'accepted'
  | 'transient_failure'
  | 'permanent_failure'
  | 'ambiguous';

/**
 * Deterministic mock FCM transport for local Emulator and unit tests.
 * Never makes external network calls or sends real pushes.
 */
export class MockFcmTransport implements FcmTransport {
  public readonly sent: FcmTopicPayload[] = [];
  private readonly topicOverrides = new Map<NotificationTopic, MockFcmOutcome>();
  private counter = 0;

  setTopicOutcome(topic: NotificationTopic, outcome: MockFcmOutcome): void {
    this.topicOverrides.set(topic, outcome);
  }

  clearOverrides(): void {
    this.topicOverrides.clear();
  }

  async sendToTopic(payload: FcmTopicPayload): Promise<FcmTopicResult> {
    this.sent.push(payload);
    const outcome = this.topicOverrides.get(payload.topic) ?? 'accepted';
    if (outcome === 'accepted') {
      this.counter += 1;
      return {
        topic: payload.topic,
        outcome: 'accepted',
        messageId: `projects/cyberelle-security/messages/mock-${this.counter}`,
        errorCode: null,
        errorMessage: null,
      };
    }
    if (outcome === 'transient_failure') {
      return {
        topic: payload.topic,
        outcome: 'transient_failure',
        messageId: null,
        errorCode: 'messaging/server-unavailable',
        errorMessage: 'Simulated transient FCM outage',
      };
    }
    if (outcome === 'ambiguous') {
      return {
        topic: payload.topic,
        outcome: 'ambiguous',
        messageId: null,
        errorCode: 'messaging/unknown',
        errorMessage: 'Simulated ambiguous timeout',
      };
    }
    return {
      topic: payload.topic,
      outcome: 'permanent_failure',
      messageId: null,
      errorCode: 'messaging/invalid-argument',
      errorMessage: 'Simulated permanent payload rejection',
    };
  }
}
