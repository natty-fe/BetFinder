# BetFinder Cloud Setup Checklist

Use this while Flutter and Android Studio download.

## 1. GitHub

Create a GitHub account if needed:

```text
https://github.com
```

Create a new repository:

```text
Name: BetFinder
Visibility: Private for now
```

Do not commit secrets.

## 2. Supabase

Create a Supabase project:

```text
https://supabase.com/dashboard
```

Save these values locally:

```text
Project URL
anon public key
service_role key
JWT Secret
Project ref
```

Where to find them:

```text
Project Settings > API
Project Settings > API > JWT Settings
```

Apply migrations:

```powershell
cd C:\Users\natha\Desktop\BetFinder\betfinder-app
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

Confirm these tables:

```text
profiles
properties
amenities
property_amenities
```

## 3. Brevo

Create a free Brevo account:

```text
https://www.brevo.com
```

Go to:

```text
Settings > SMTP & API > SMTP
```

Copy:

```text
SMTP login
SMTP key
```

Use these in Supabase:

```text
Authentication > Settings > SMTP Settings
```

Values:

```text
Enable custom SMTP: ON
Sender name: BetFinder
SMTP host: smtp-relay.brevo.com
SMTP port: 587
SMTP username: your Brevo SMTP login
SMTP password: your Brevo SMTP key
```

Use port `2525` if `587` fails.

## 4. Vercel

Create a Vercel account:

```text
https://vercel.com
```

Import the GitHub repository.

Project settings:

```text
Root directory: betfinder-backend
```

Environment variables:

```text
NODE_ENV=production
SUPABASE_URL=your Supabase project URL
SUPABASE_SERVICE_ROLE_KEY=your Supabase service_role key
SUPABASE_JWT_SECRET=your Supabase JWT secret
```

Deploy and test:

```text
https://your-vercel-project.vercel.app/health
```

Expected:

```json
{"status":"ok"}
```

## 5. Send back to Codex

Do not send secret keys.

Send only:

```text
Supabase db push passed: yes/no
Vercel health URL:
Brevo SMTP connected in Supabase: yes/no
GitHub repo pushed: yes/no
```
