ALTER TABLE profiles ADD COLUMN pending_email TEXT;
ALTER TABLE profiles ADD COLUMN email_otp_code TEXT;
ALTER TABLE profiles ADD COLUMN email_otp_expires_at TEXT;
ALTER TABLE profiles ADD COLUMN pending_phone TEXT;
ALTER TABLE profiles ADD COLUMN phone_otp_code TEXT;
ALTER TABLE profiles ADD COLUMN phone_otp_expires_at TEXT;
