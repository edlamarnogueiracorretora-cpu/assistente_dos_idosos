-- ============================================================
-- 002_schema.sql
-- Schema principal — tabelas e enums
-- ============================================================

-- ── Enums ────────────────────────────────────────────────────
CREATE TYPE public.user_role AS ENUM ('elderly', 'family', 'caregiver');
CREATE TYPE public.med_status AS ENUM ('taken', 'skipped', 'snoozed');
CREATE TYPE public.routine_category AS ENUM ('food', 'medicine', 'exercise', 'sleep', 'water', 'activity');

-- ══════════════════════════════════════════════════════════════
-- USUÁRIOS E PERFIS
-- ══════════════════════════════════════════════════════════════

-- Perfis públicos (extensão de auth.users)
CREATE TABLE public.profiles (
  id           UUID         PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name         TEXT         NOT NULL CHECK (char_length(name) BETWEEN 2 AND 120),
  phone        TEXT         CHECK (phone ~ '^\+?[0-9\s\-\(\)]{7,20}$' OR phone IS NULL),
  role         user_role    NOT NULL DEFAULT 'family',
  photo_url    TEXT,
  fcm_token    TEXT,        -- token Firebase Cloud Messaging (push remoto futuro)
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ══════════════════════════════════════════════════════════════
-- IDOSOS
-- ══════════════════════════════════════════════════════════════

CREATE TABLE public.elderly (
  id           UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  name         TEXT         NOT NULL CHECK (char_length(name) BETWEEN 2 AND 120),
  birth_date   DATE         NOT NULL CHECK (birth_date < CURRENT_DATE),
  photo_url    TEXT,
  notes        TEXT,        -- observações gerais (condições médicas, alergias)
  created_by   UUID         NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Vínculos: idoso <-> familiar/cuidador
CREATE TABLE public.elderly_users (
  id             UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id     UUID         NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  user_id        UUID         NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  can_view       BOOLEAN      NOT NULL DEFAULT TRUE,
  can_edit       BOOLEAN      NOT NULL DEFAULT FALSE,
  receive_alerts BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  UNIQUE(elderly_id, user_id)
);

-- ══════════════════════════════════════════════════════════════
-- MEDICAMENTOS
-- ══════════════════════════════════════════════════════════════

CREATE TABLE public.medications (
  id           UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id   UUID         NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  name         TEXT         NOT NULL CHECK (char_length(name) BETWEEN 1 AND 200),
  dose         TEXT         NOT NULL,
  frequency    TEXT         NOT NULL,
  times        TEXT[]       NOT NULL DEFAULT '{}',
  notes        TEXT,
  active       BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE public.medication_confirmations (
  id              UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  medication_id   UUID         NOT NULL REFERENCES public.medications(id) ON DELETE CASCADE,
  user_id         UUID         REFERENCES public.profiles(id) ON DELETE SET NULL,
  status          med_status   NOT NULL,
  confirmed_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  notes           TEXT
);

-- ══════════════════════════════════════════════════════════════
-- ROTINA
-- ══════════════════════════════════════════════════════════════

CREATE TABLE public.routine_items (
  id           UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id   UUID              NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  title        TEXT              NOT NULL CHECK (char_length(title) BETWEEN 1 AND 100),
  subtitle     TEXT,
  time         TEXT              NOT NULL CHECK (time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  category     routine_category  NOT NULL DEFAULT 'activity',
  sort_order   INTEGER           NOT NULL DEFAULT 0,
  active       BOOLEAN           NOT NULL DEFAULT TRUE,
  created_at   TIMESTAMPTZ       NOT NULL DEFAULT NOW()
);

CREATE TABLE public.routine_confirmations (
  id               UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  routine_item_id  UUID         NOT NULL REFERENCES public.routine_items(id) ON DELETE CASCADE,
  user_id          UUID         REFERENCES public.profiles(id) ON DELETE SET NULL,
  confirmed_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Hidratação diária
CREATE TABLE public.water_logs (
  id           UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id   UUID         NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  cups         INTEGER      NOT NULL DEFAULT 0 CHECK (cups >= 0),
  goal_cups    INTEGER      NOT NULL DEFAULT 8 CHECK (goal_cups BETWEEN 1 AND 20),
  date         DATE         NOT NULL DEFAULT CURRENT_DATE,
  updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  UNIQUE(elderly_id, date)
);

-- ══════════════════════════════════════════════════════════════
-- SAÚDE
-- ══════════════════════════════════════════════════════════════

CREATE TABLE public.vaccines (
  id           UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id   UUID         NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  name         TEXT         NOT NULL,
  applied_at   DATE         NOT NULL,
  next_dose    DATE         CHECK (next_dose > applied_at OR next_dose IS NULL),
  notes        TEXT,
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE public.appointments (
  id            UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id    UUID         NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  specialty     TEXT         NOT NULL,
  doctor_name   TEXT         NOT NULL,
  location      TEXT         NOT NULL,
  date_time     TIMESTAMPTZ  NOT NULL,
  notes         TEXT,
  status        TEXT         NOT NULL DEFAULT 'scheduled'
                             CHECK (status IN ('scheduled','completed','cancelled')),
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ══════════════════════════════════════════════════════════════
-- EMERGÊNCIAS
-- ══════════════════════════════════════════════════════════════

CREATE TABLE public.emergencies (
  id            UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id    UUID         NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  triggered_by  UUID         REFERENCES public.profiles(id) ON DELETE SET NULL,
  latitude      NUMERIC(9,6),
  longitude     NUMERIC(9,6),
  resolved_at   TIMESTAMPTZ,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ══════════════════════════════════════════════════════════════
-- CHAT IA
-- ══════════════════════════════════════════════════════════════

CREATE TABLE public.chat_messages (
  id           UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id   UUID         NOT NULL REFERENCES public.elderly(id) ON DELETE CASCADE,
  user_id      UUID         REFERENCES public.profiles(id) ON DELETE SET NULL,
  role         TEXT         NOT NULL CHECK (role IN ('user','assistant','system')),
  content      TEXT         NOT NULL CHECK (char_length(content) BETWEEN 1 AND 8000),
  tokens_used  INTEGER,
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ══════════════════════════════════════════════════════════════
-- NOTIFICAÇÕES (log de alertas enviados)
-- ══════════════════════════════════════════════════════════════

CREATE TABLE public.notifications_log (
  id           UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  elderly_id   UUID         REFERENCES public.elderly(id) ON DELETE CASCADE,
  user_id      UUID         REFERENCES public.profiles(id) ON DELETE SET NULL,
  type         TEXT         NOT NULL, -- 'medication', 'routine', 'water', 'sos', 'appointment'
  title        TEXT         NOT NULL,
  body         TEXT         NOT NULL,
  sent_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  read_at      TIMESTAMPTZ
);
