import { escapeHtml, renderEmailLayout } from './layout.template';
import { formatTime24To12 } from '../../lib/time-format';

export interface BookingEmailTemplateParams {
  readonly professionalName: string;
  readonly clientName: string;
  readonly serviceTitle: string;
  readonly appointmentDate: string;
  readonly appointmentTime: string;
  readonly acceptUrl: string;
  readonly declineUrl: string;
}

export function renderBookingRequestProfessionalEmail(params: BookingEmailTemplateParams): {
  subject: string;
  html: string;
} {
  return {
    subject: `New Booking: ${params.clientName} — ${params.serviceTitle}`,
    html: renderEmailLayout({
      title: 'New Appointment Request',
      badge: 'BOOKING',
      subtitle: `${params.clientName} requested a session with you.`,
      bodyHtml: `
        <p style="margin: 0 0 16px 0;">Hello <strong>${escapeHtml(params.professionalName)}</strong>, you have a new appointment request awaiting confirmation:</p>

        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color: #f8fafc; border: 1px solid #e2e8f0; border-radius: 12px; margin-bottom: 22px;">
          <tr>
            <td style="padding: 16px 18px;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="font-size: 13px;">
                <tr>
                  <td style="padding: 5px 0; color: #64748b; width: 120px;">Client</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0f172a;">${escapeHtml(params.clientName)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Service</td>
                  <td style="padding: 5px 0; font-weight: 600; color: #0f172a;">${escapeHtml(params.serviceTitle)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Date</td>
                  <td style="padding: 5px 0; font-weight: 600; color: #0f172a;">${escapeHtml(params.appointmentDate)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Time</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0d9488;">${escapeHtml(formatTime24To12(params.appointmentTime))}</td>
                </tr>
              </table>
            </td>
          </tr>
        </table>

        <div style="margin: 8px 0 4px 0;">
          <a href="${escapeHtml(params.acceptUrl)}" style="display: inline-block; background-color: #0d9488; color: #ffffff; padding: 12px 22px; border-radius: 10px; text-decoration: none; font-weight: 700; font-size: 13px; margin-right: 10px;">
            Confirm Appointment
          </a>
          <a href="${escapeHtml(params.declineUrl)}" style="display: inline-block; background-color: #fef2f2; color: #dc2626; border: 1px solid #fecaca; padding: 11px 20px; border-radius: 10px; text-decoration: none; font-weight: 700; font-size: 13px;">
            Decline
          </a>
        </div>
      `,
      footerNote: 'You can also manage all appointments inside your Profilease Practitioner Portal.',
    }),
  };
}

export function renderBookingReceivedClientEmail(params: {
  readonly professionalName: string;
  readonly clientName: string;
  readonly serviceTitle: string;
  readonly appointmentDate: string;
  readonly appointmentTime: string;
}): { subject: string; html: string } {
  return {
    subject: `Appointment Received: ${params.serviceTitle} with ${params.professionalName}`,
    html: renderEmailLayout({
      title: 'Appointment Request Received',
      badge: 'PENDING CONFIRMATION',
      subtitle: `Your booking with ${params.professionalName} has been logged.`,
      bodyHtml: `
        <p style="margin: 0 0 16px 0;">Hello <strong>${escapeHtml(params.clientName)}</strong>, thank you for booking with <strong>${escapeHtml(params.professionalName)}</strong>. Here are your appointment details:</p>

        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color: #f8fafc; border: 1px solid #e2e8f0; border-radius: 12px;">
          <tr>
            <td style="padding: 16px 18px;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="font-size: 13px;">
                <tr>
                  <td style="padding: 5px 0; color: #64748b; width: 120px;">Practitioner</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0f172a;">${escapeHtml(params.professionalName)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Service</td>
                  <td style="padding: 5px 0; font-weight: 600; color: #0f172a;">${escapeHtml(params.serviceTitle)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Scheduled Date</td>
                  <td style="padding: 5px 0; font-weight: 600; color: #0f172a;">${escapeHtml(params.appointmentDate)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Time Slot</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0d9488;">${escapeHtml(formatTime24To12(params.appointmentTime))}</td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      `,
      footerNote: 'You will receive an update once the practitioner confirms your slot.',
    }),
  };
}
