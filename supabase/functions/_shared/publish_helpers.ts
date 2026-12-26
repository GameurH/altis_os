// Shared validation and error-mapping helpers for `publish-program-week` (Deno runtime).

import { CORS_HEADERS, isUuid, jsonResponse } from './invite_helpers.ts';

export { CORS_HEADERS, isUuid, jsonResponse };

const ISO_DATE_REGEX = /^(\d{4})-(\d{2})-(\d{2})$/;

export function isIsoDate(value: unknown): value is string {
  if (typeof value !== 'string') return false;
  const match = ISO_DATE_REGEX.exec(value);
  if (!match) return false;
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  const parsed = new Date(Date.UTC(year, month - 1, day));
  return (
    parsed.getUTCFullYear() === year &&
    parsed.getUTCMonth() === month - 1 &&
    parsed.getUTCDate() === day
  );
}

export interface PublishWeekRequest {
  club_id: string;
  program_id: string;
  program_week_id: string;
  expected_version: number;
  group_ids: string[];
  starts_on: string;
  ends_on: string | null;
  active_week_offset: number;
  acknowledge_non_medical: boolean;
}

export function parsePublishWeekBody(
  raw: unknown,
):
  | { ok: true; value: PublishWeekRequest }
  | { ok: false; status: number; code: string; error: string } {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) {
    return {
      ok: false,
      status: 400,
      code: 'INVALID_BODY',
      error: 'Invalid JSON body',
    };
  }

  const body = raw as Record<string, unknown>;
  const clubId = body.club_id;
  const programId = body.program_id;
  const programWeekId = body.program_week_id;
  const expectedVersion = body.expected_version;
  const rawGroupIds = body.group_ids;
  const rawStartsOn = body.starts_on;
  const rawEndsOn = body.ends_on;
  const rawOffset = body.active_week_offset;
  const rawAck = body.acknowledge_non_medical;

  if (!isUuid(clubId) || !isUuid(programId) || !isUuid(programWeekId)) {
    return {
      ok: false,
      status: 400,
      code: 'INVALID_IDS',
      error: 'Valid club_id, program_id, and program_week_id UUIDs are required',
    };
  }

  if (
    typeof expectedVersion !== 'number' ||
    !Number.isInteger(expectedVersion) ||
    expectedVersion < 1 ||
    expectedVersion > 2147483647
  ) {
    return {
      ok: false,
      status: 400,
      code: 'INVALID_VERSION',
      error: 'expected_version must be an integer between 1 and 2147483647',
    };
  }

  if (!Array.isArray(rawGroupIds) || rawGroupIds.length === 0) {
    return {
      ok: false,
      status: 422,
      code: 'VALIDATION_ERROR',
      error: 'group_ids must be a non-empty array of UUIDs',
    };
  }

  const dedupedGroups = new Set<string>();
  for (const gid of rawGroupIds) {
    if (!isUuid(gid)) {
      return {
        ok: false,
        status: 400,
        code: 'INVALID_GROUP_ID',
        error: 'Every entry in group_ids must be a valid UUID',
      };
    }
    dedupedGroups.add(gid);
  }

  const todayUtc = new Date().toISOString().slice(0, 10);
  const startsOn = rawStartsOn === undefined || rawStartsOn === null
    ? todayUtc
    : rawStartsOn;
  if (!isIsoDate(startsOn)) {
    return {
      ok: false,
      status: 400,
      code: 'INVALID_DATE',
      error: 'starts_on must be a valid YYYY-MM-DD date',
    };
  }

  let endsOn: string | null = null;
  if (rawEndsOn !== undefined && rawEndsOn !== null) {
    if (!isIsoDate(rawEndsOn)) {
      return {
        ok: false,
        status: 400,
        code: 'INVALID_DATE',
        error: 'ends_on must be a valid YYYY-MM-DD date',
      };
    }
    if (rawEndsOn < startsOn) {
      return {
        ok: false,
        status: 422,
        code: 'INVALID_DATE_RANGE',
        error: 'ends_on must be on or after starts_on',
      };
    }
    endsOn = rawEndsOn;
  }

  const activeWeekOffset = rawOffset === undefined || rawOffset === null
    ? 0
    : rawOffset;
  if (
    typeof activeWeekOffset !== 'number' ||
    !Number.isInteger(activeWeekOffset) ||
    activeWeekOffset < -1000 ||
    activeWeekOffset > 1000
  ) {
    return {
      ok: false,
      status: 400,
      code: 'INVALID_WEEK_OFFSET',
      error: 'active_week_offset must be an integer between -1000 and 1000',
    };
  }

  const acknowledgeNonMedical = rawAck === undefined || rawAck === null
    ? false
    : rawAck;
  if (typeof acknowledgeNonMedical !== 'boolean') {
    return {
      ok: false,
      status: 400,
      code: 'INVALID_ACK_FLAG',
      error: 'acknowledge_non_medical must be a boolean',
    };
  }

  return {
    ok: true,
    value: {
      club_id: clubId,
      program_id: programId,
      program_week_id: programWeekId,
      expected_version: expectedVersion,
      group_ids: Array.from(dedupedGroups),
      starts_on: startsOn,
      ends_on: endsOn,
      active_week_offset: activeWeekOffset,
      acknowledge_non_medical: acknowledgeNonMedical,
    },
  };
}

export function mapPublishRpcError(error: {
  code?: string;
  message?: string;
}): { status: number; code: string; error: string } {
  const message = error.message?.trim() || 'Failed to publish program week';
  switch (error.code) {
    case '40001':
      return { status: 409, code: 'VERSION_CONFLICT', error: message };
    case '42501':
      return { status: 403, code: 'FORBIDDEN', error: message };
    case 'P0002':
      return { status: 404, code: 'NOT_FOUND', error: message };
    case '22023':
      return {
        status: 422,
        code: message.includes('Non-medical')
          ? 'NON_MEDICAL_ACK_REQUIRED'
          : 'VALIDATION_ERROR',
        error: message,
      };
    default:
      return {
        status: 500,
        code: 'PUBLISH_FAILED',
        error: 'Failed to publish program week',
      };
  }
}
