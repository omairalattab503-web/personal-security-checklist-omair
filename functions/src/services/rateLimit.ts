export interface RateLimitRule {
  windowMs: number;
  maxRequests: number;
}

/**
 * Reconciled Phase 04 M1 + M8 notification rate-limit policy.
 * Enforced atomically inside Firestore transactions in `notifications/service.ts`
 * using rolling 60-minute buckets at `/notification_rate_limits/platform` and
 * `/notification_rate_limits/admin_<uid>`.
 */
export const NOTIFICATION_DEFAULT_PLATFORM_HOURLY_LIMIT = 5;
export const NOTIFICATION_HARD_PLATFORM_HOURLY_CAP = 20;
export const NOTIFICATION_PER_ADMIN_HOURLY_CAP = 5;

export const RATE_LIMIT_RULES = {
  createUploadTicket: { windowMs: 60 * 60 * 1000, maxRequests: 20 },
  sendNotification: {
    windowMs: 60 * 60 * 1000,
    maxRequests: NOTIFICATION_PER_ADMIN_HOURLY_CAP,
  },
  adminWrite: { windowMs: 60 * 1000, maxRequests: 60 },
} as const satisfies Record<string, RateLimitRule>;

/**
 * Deterministic in-memory sliding-window rate limiter suitable for unit tests
 * and single-instance warm containers. Backed by durable Firestore buckets
 * when multi-instance enforcement is enabled in M3/M8.
 */
export class SlidingWindowRateLimiter {
  private readonly buckets = new Map<string, number[]>();

  consume(
    key: string,
    rule: RateLimitRule,
    nowMs: number = Date.now(),
  ): { allowed: boolean; remaining: number; retryAfterMs: number } {
    const cutoff = nowMs - rule.windowMs;
    const prev = this.buckets.get(key) ?? [];
    const active = prev.filter((ts) => ts > cutoff);

    if (active.length >= rule.maxRequests) {
      const oldest = active[0];
      this.buckets.set(key, active);
      return {
        allowed: false,
        remaining: 0,
        retryAfterMs: Math.max(0, oldest + rule.windowMs - nowMs),
      };
    }

    active.push(nowMs);
    this.buckets.set(key, active);
    return {
      allowed: true,
      remaining: rule.maxRequests - active.length,
      retryAfterMs: 0,
    };
  }

  reset(key?: string): void {
    if (key) {
      this.buckets.delete(key);
    } else {
      this.buckets.clear();
    }
  }
}
