// Shared helpers for ALTIS club invite Edge Functions (Deno runtime).

export const CORS_HEADERS: Record<string, string> = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers':
    'authorization, x-client-info, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
};

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export function jsonResponse(
  payload: Record<string, unknown>,
  status: number,
): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: {
      ...CORS_HEADERS,
      'content-type': 'application/json',
    },
  });
}

export async function sha256Hex(input: string): Promise<string> {
  const data = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest('SHA-256', data);
  const bytes = new Uint8Array(digest);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

export function generateInviteToken(): string {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  let binary = '';
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
}

export function isUuid(value: unknown): value is string {
  return typeof value === 'string' && UUID_REGEX.test(value);
}

export function normalizeEmail(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  const trimmed = value.trim().toLowerCase();
  if (!EMAIL_REGEX.test(trimmed)) return null;
  return trimmed;
}

export function parseExpiresInHours(value: unknown): number | null {
  if (value === undefined || value === null) return 72;
  if (typeof value !== 'number' || !Number.isInteger(value)) return null;
  if (value < 1 || value > 168) return null;
  return value;
}

export type InviteTargetRole = 'head_coach' | 'group_coach' | 'athlete';

export function validateInvitePermission(
  callerRole: string,
  targetRole: unknown,
): { ok: true; role: InviteTargetRole } | { ok: false; status: number; error: string } {
  if (
    targetRole !== 'head_coach' &&
    targetRole !== 'group_coach' &&
    targetRole !== 'athlete'
  ) {
    return {
      ok: false,
      status: 400,
      error: 'role must be head_coach, group_coach, or athlete',
    };
  }

  if (callerRole === 'club_owner') {
    return { ok: true, role: targetRole };
  }

  if (callerRole === 'head_coach') {
    if (targetRole === 'group_coach' || targetRole === 'athlete') {
      return { ok: true, role: targetRole };
    }
    return {
      ok: false,
      status: 403,
      error: 'head_coach cannot invite head_coach members',
    };
  }

  return {
    ok: false,
    status: 403,
    error: 'Only club_owner or head_coach may create invites',
  };
}
