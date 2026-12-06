// What a device may send, and what partners are told about it.
// The allowed events mirror build-guides/ARCHITECTURE.md "Data that leaves the device".

export const QUIET_MS = 6 * 60 * 60 * 1000; // no check-in for 6 hours: "went quiet"
const MAX_AGE_MS = 30 * 24 * 60 * 60 * 1000;
const MAX_SKEW_MS = 5 * 60 * 1000;

const FLAG_CATEGORIES = new Set(['adult_or_malware', 'filter_bypass', 'parent_rule']);

const isStr = (v, max) => typeof v === 'string' && v.length > 0 && v.length <= max;

/**
 * Returns a clean copy of an event with only allowed fields, or null to drop it.
 * Anything unexpected is dropped rather than stored (ARCHITECTURE rule 6: collect the minimum).
 */
export function cleanEvent(e, now = Date.now()) {
  if (!e || typeof e !== 'object') return null;
  const at = Number(e.at);
  if (!Number.isFinite(at) || at < now - MAX_AGE_MS || at > now + MAX_SKEW_MS) return null;
  switch (e.type) {
    case 'vpn_state_changed':
      if (e.state !== 'on' && e.state !== 'off') return null;
      return { type: e.type, at, state: e.state, ...(isStr(e.reason, 40) ? { reason: e.reason } : {}) };
    case 'flagged_domain':
      if (!isStr(e.domain, 253) || !FLAG_CATEGORIES.has(e.category)) return null;
      return { type: e.type, at, domain: e.domain.toLowerCase(), category: e.category };
    case 'user_checkin':
      if (!isStr(e.message, 500)) return null;
      return { type: e.type, at, message: e.message };
    case 'tamper_detected':
      if (!isStr(e.kind, 40)) return null;
      return { type: e.type, at, kind: e.kind };
    default:
      return null;
  }
}

const CATEGORY_TEXT = {
  adult_or_malware: 'An adult or unsafe site',
  filter_bypass: 'A filter-bypass tool',
  parent_rule: 'A site blocked by a family rule',
};

/**
 * The alert a partner gets for one event, or null for none. Partners see the category and time,
 * never the domain (the Partners screen promises "Category and time only").
 * `push` marks alerts that should notify right away.
 */
export function alertFor(event, { ownerName = 'Your friend', shareFlagged = true } = {}) {
  const who = ownerName;
  switch (event.type) {
    case 'vpn_state_changed':
      if (event.state === 'on') {
        return { kind: 'protection_on', title: 'Protection turned on', body: `Steadfast is on again for ${who}.`, push: false };
      }
      return {
        kind: 'protection_off',
        title: 'Protection turned off',
        body: event.reason === 'stopped_unexpectedly'
          ? `Steadfast stopped unexpectedly on ${who}'s phone.`
          : `Steadfast was turned off on ${who}'s phone.`,
        push: true,
      };
    case 'flagged_domain':
      if (!shareFlagged) return null;
      return {
        kind: 'flagged',
        category: event.category,
        title: 'A site was blocked',
        body: `${CATEGORY_TEXT[event.category]} was blocked on ${who}'s phone.`,
        push: event.category !== 'parent_rule', // family rules (e.g. YouTube) would be noisy
      };
    case 'user_checkin':
      return { kind: 'reached_out', title: `${who} reached out`, body: event.message, push: true };
    case 'tamper_detected':
      if (event.kind === 'uninstall_protection_off') {
        return {
          kind: 'tamper',
          title: 'Uninstall protection turned off',
          body: `Steadfast can now be deleted from ${who}'s phone. If it is, you'll hear that the phone went quiet.`,
          push: true,
        };
      }
      return { kind: 'tamper', title: 'Steadfast was tampered with', body: `Something tried to disable Steadfast on ${who}'s phone.`, push: true };
    default:
      return null;
  }
}

export function quietAlert(ownerName = 'Your friend') {
  return {
    kind: 'went_quiet',
    title: `${ownerName}'s phone went quiet`,
    body: 'No check-in for 6 hours. Steadfast may have been removed, or the phone is off.',
    push: true,
  };
}

export function backOnlineAlert(ownerName = 'Your friend') {
  return { kind: 'back_online', title: `${ownerName}'s phone is checking in again`, body: 'Steadfast is reporting again.', push: false };
}

/** Builds the push for one alert. Title and body only: never a domain (see alertFor). */
export function pushMessage(tokens, { title, body }) {
  return {
    tokens,
    notification: { title, body },
    // High priority wakes a dozing phone; the channel is created by the app (lib/backend/push.dart).
    android: { priority: 'high', notification: { channelId: 'partner_alerts' } },
    apns: { payload: { aps: { sound: 'default' } } },
  };
}

/** Readable invite codes: no 0/O or 1/I. */
export const INVITE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
