/**
 * Formats a 24-hour "HH:mm" time string (e.g. "14:30") into 12-hour format ("2:30 PM").
 * Passes through non-matching strings unchanged.
 */
export function formatTime24To12(hhmm: string | null | undefined): string {
  if (!hhmm) return '';
  const trimmed = hhmm.trim();
  const match = /^(\d{1,2}):(\d{2})$/.exec(trimmed);
  if (!match) return trimmed;
  const h = Number(match[1]);
  const m = Number(match[2]);
  if (Number.isNaN(h) || Number.isNaN(m) || h < 0 || h > 23 || m < 0 || m > 59) {
    return trimmed;
  }
  const period = h >= 12 ? 'PM' : 'AM';
  const hour12 = h % 12 === 0 ? 12 : h % 12;
  return `${hour12}:${m.toString().padStart(2, '0')} ${period}`;
}
