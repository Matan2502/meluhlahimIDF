/**
 * Shared helpers and constants used across Cloud Functions.
 */

/**
 * Maps a user's accumulated points to a Hebrew display rank.
 *
 * Thresholds:
 *   0+   -> 'טירון'    (Recruit)
 *   51+  -> 'לוחם'     (Fighter)
 *   201+ -> 'מקצוען'   (Professional)
 *   501+ -> 'אגדה'     (Legend)
 */
export function rankForPoints(points: number): string {
  if (points >= 501) return "אגדה";
  if (points >= 201) return "מקצוען";
  if (points >= 51) return "לוחם";
  return "טירון";
}

/** Human-readable Hebrew label for a report type. */
export function reportTypeLabel(type: string): string {
  switch (type) {
    case "mp":
      return "מ\"צ";
    case "rsr":
      return "רס\"ר";
    case "clean":
      return "נקי";
    default:
      return type;
  }
}
