-- ============================================================
-- 006_rls.sql
-- Row Level Security — todas as tabelas
-- ============================================================

ALTER TABLE public.profiles              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.elderly               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.elderly_users         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medications           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medication_confirmations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.routine_items         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.routine_confirmations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.water_logs            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vaccines              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergencies           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_messages         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications_log     ENABLE ROW LEVEL SECURITY;

-- ── PROFILES ─────────────────────────────────────────────────
CREATE POLICY "profiles_select_own"
  ON public.profiles FOR SELECT
  USING (id = auth.uid());

CREATE POLICY "profiles_select_linked"
  ON public.profiles FOR SELECT
  USING (
    id IN (
      SELECT e.created_by FROM public.elderly e
      JOIN public.elderly_users eu ON eu.elderly_id = e.id
      WHERE eu.user_id = auth.uid()
    )
  );

CREATE POLICY "profiles_update_own"
  ON public.profiles FOR UPDATE
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- ── ELDERLY ──────────────────────────────────────────────────
CREATE POLICY "elderly_select"
  ON public.elderly FOR SELECT
  USING (public.fn_has_elderly_access(id));

CREATE POLICY "elderly_insert"
  ON public.elderly FOR INSERT
  WITH CHECK (created_by = auth.uid());

CREATE POLICY "elderly_update"
  ON public.elderly FOR UPDATE
  USING (
    created_by = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.elderly_users
      WHERE elderly_id = elderly.id AND user_id = auth.uid() AND can_edit = TRUE
    )
  );

-- ── ELDERLY_USERS ─────────────────────────────────────────────
CREATE POLICY "elderly_users_select"
  ON public.elderly_users FOR SELECT
  USING (
    user_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.elderly WHERE id = elderly_users.elderly_id AND created_by = auth.uid()
    )
  );

CREATE POLICY "elderly_users_manage"
  ON public.elderly_users FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.elderly WHERE id = elderly_users.elderly_id AND created_by = auth.uid()
    )
  );

-- ── MEDICATIONS ──────────────────────────────────────────────
CREATE POLICY "medications_select"
  ON public.medications FOR SELECT
  USING (public.fn_has_elderly_access(elderly_id));

CREATE POLICY "medications_insert"
  ON public.medications FOR INSERT
  WITH CHECK (public.fn_has_elderly_access(elderly_id));

CREATE POLICY "medications_update"
  ON public.medications FOR UPDATE
  USING (public.fn_has_elderly_access(elderly_id));

-- ── MEDICATION_CONFIRMATIONS ──────────────────────────────────
CREATE POLICY "med_conf_all"
  ON public.medication_confirmations FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.medications m
      WHERE m.id = medication_confirmations.medication_id
        AND public.fn_has_elderly_access(m.elderly_id)
    )
  );

-- ── ROUTINE_ITEMS ─────────────────────────────────────────────
CREATE POLICY "routine_items_select"
  ON public.routine_items FOR SELECT
  USING (public.fn_has_elderly_access(elderly_id));

CREATE POLICY "routine_items_insert"
  ON public.routine_items FOR INSERT
  WITH CHECK (public.fn_has_elderly_access(elderly_id));

CREATE POLICY "routine_items_update"
  ON public.routine_items FOR UPDATE
  USING (public.fn_has_elderly_access(elderly_id));

-- ── ROUTINE_CONFIRMATIONS ─────────────────────────────────────
CREATE POLICY "routine_conf_all"
  ON public.routine_confirmations FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.routine_items ri
      WHERE ri.id = routine_confirmations.routine_item_id
        AND public.fn_has_elderly_access(ri.elderly_id)
    )
  );

-- ── WATER_LOGS ───────────────────────────────────────────────
CREATE POLICY "water_logs_all"
  ON public.water_logs FOR ALL
  USING (public.fn_has_elderly_access(elderly_id));

-- ── VACCINES ─────────────────────────────────────────────────
CREATE POLICY "vaccines_select"
  ON public.vaccines FOR SELECT
  USING (public.fn_has_elderly_access(elderly_id));

CREATE POLICY "vaccines_insert"
  ON public.vaccines FOR INSERT
  WITH CHECK (public.fn_has_elderly_access(elderly_id));

-- ── APPOINTMENTS ─────────────────────────────────────────────
CREATE POLICY "appointments_select"
  ON public.appointments FOR SELECT
  USING (public.fn_has_elderly_access(elderly_id));

CREATE POLICY "appointments_insert"
  ON public.appointments FOR INSERT
  WITH CHECK (public.fn_has_elderly_access(elderly_id));

CREATE POLICY "appointments_update"
  ON public.appointments FOR UPDATE
  USING (public.fn_has_elderly_access(elderly_id));

-- ── EMERGENCIES ──────────────────────────────────────────────
CREATE POLICY "emergencies_all"
  ON public.emergencies FOR ALL
  USING (public.fn_has_elderly_access(elderly_id));

-- ── CHAT_MESSAGES ─────────────────────────────────────────────
CREATE POLICY "chat_messages_all"
  ON public.chat_messages FOR ALL
  USING (public.fn_has_elderly_access(elderly_id));

-- ── NOTIFICATIONS_LOG ─────────────────────────────────────────
CREATE POLICY "notif_log_select"
  ON public.notifications_log FOR SELECT
  USING (
    user_id = auth.uid()
    OR (elderly_id IS NOT NULL AND public.fn_has_elderly_access(elderly_id))
  );

CREATE POLICY "notif_log_insert"
  ON public.notifications_log FOR INSERT
  WITH CHECK (user_id = auth.uid() OR auth.uid() IS NOT NULL);
