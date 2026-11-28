ALTER TABLE profiles ADD COLUMN whatsapp_phone_number_id TEXT;
ALTER TABLE profiles ADD COLUMN whatsapp_access_token TEXT;
ALTER TABLE profiles ADD COLUMN whatsapp_template_name TEXT;
ALTER TABLE profiles ADD COLUMN whatsapp_managed_billing INTEGER NOT NULL DEFAULT 0;
