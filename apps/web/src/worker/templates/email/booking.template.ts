import { escapeHtml, renderEmailLayout } from './layout.template';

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
    subject: `New Booking: ${params.clientName} - ${params.serviceTitle}`,
    html: renderEmailLayout({
      title: 'New Appointment Request',
      bodyHtml: `
        <p><strong>${escapeHtml(params.clientName)}</strong> booked <strong>${escapeHtml(params.serviceTitle)}</strong>.</p>
        <p>Date: ${escapeHtml(params.appointmentDate)} at ${escapeHtml(params.appointmentTime)}</p>
        <div style="margin: 24px 0;">
          <a href="${escapeHtml(params.acceptUrl)}" style="background: #0d9488; color: #fff; padding: 10px 18px; text-decoration: none; font-weight: bold; margin-right: 12px; display: inline-block;">ACCEPT APPOINTMENT</a>
          <a href="${escapeHtml(params.declineUrl)}" style="background: #ef4444; color: #fff; padding: 10px 18px; text-decoration: none; font-weight: bold; display: inline-block;">DECLINE</a>
        </div>
      `,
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
      bodyHtml: `
        <p>Hello ${escapeHtml(params.clientName)}, your request for <strong>${escapeHtml(params.serviceTitle)}</strong> with <strong>${escapeHtml(params.professionalName)}</strong> is being processed.</p>
        <p>Scheduled: ${escapeHtml(params.appointmentDate)} at ${escapeHtml(params.appointmentTime)}</p>
      `,
    }),
  };
}
