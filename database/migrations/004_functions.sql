-- ============================================================
-- 004_functions.sql
-- Funções PostgreSQL
-- ============================================================

-- ── Atualiza updated_at automaticamente ──────────────────────
CREATE OR REPLACE FUNCTION public.fn_update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

-- ── Verifica acesso ao idoso ──────────────────────────────────
-- Retorna TRUE se o usuário autenticado tem acesso ao idoso
CREATE OR REPLACE FUNCTION public.fn_has_elderly_access(p_elderly_id UUID)
RETURNS BOOLEAN LANGUAGE plpgsql SECURITY DEFINER STABLE AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.elderly
    WHERE id = p_elderly_id AND created_by = auth.uid()
    UNION ALL
    SELECT 1 FROM public.elderly_users
    WHERE elderly_id = p_elderly_id
      AND user_id = auth.uid()
      AND can_view = TRUE
  );
END;
$$;

-- ── Cria perfil ao registrar usuário ─────────────────────────
CREATE OR REPLACE FUNCTION public.fn_handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  INSERT INTO public.profiles (id, name, phone, role)
  VALUES (
    NEW.id,
    COALESCE(
      NULLIF(TRIM(NEW.raw_user_meta_data->>'name'), ''),
      SPLIT_PART(NEW.email, '@', 1)
    ),
    NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'phone', '')), ''),
    COALESCE(
      (NEW.raw_user_meta_data->>'role')::public.user_role,
      'family'::public.user_role
    )
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

-- ── Vincula automaticamente idoso ao criador ─────────────────
CREATE OR REPLACE FUNCTION public.fn_link_elderly_creator()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  INSERT INTO public.elderly_users (elderly_id, user_id, can_view, can_edit, receive_alerts)
  VALUES (NEW.id, NEW.created_by, TRUE, TRUE, TRUE)
  ON CONFLICT (elderly_id, user_id) DO NOTHING;
  RETURN NEW;
END;
$$;

-- ── Resumo do dia para painel familiar ───────────────────────
CREATE OR REPLACE FUNCTION public.fn_daily_summary(p_elderly_id UUID)
RETURNS JSON LANGUAGE plpgsql SECURITY DEFINER STABLE AS $$
DECLARE
  v_today DATE := CURRENT_DATE;
  v_result JSON;
BEGIN
  IF NOT public.fn_has_elderly_access(p_elderly_id) THEN
    RAISE EXCEPTION 'Access denied';
  END IF;

  SELECT json_build_object(
    'medications_total', (
      SELECT COUNT(*) FROM public.medications
      WHERE elderly_id = p_elderly_id AND active = TRUE
    ),
    'medications_taken', (
      SELECT COUNT(DISTINCT mc.medication_id)
      FROM public.medication_confirmations mc
      JOIN public.medications m ON m.id = mc.medication_id
      WHERE m.elderly_id = p_elderly_id
        AND mc.status = 'taken'
        AND mc.confirmed_at::DATE = v_today
    ),
    'routine_total', (
      SELECT COUNT(*) FROM public.routine_items
      WHERE elderly_id = p_elderly_id AND active = TRUE
    ),
    'routine_done', (
      SELECT COUNT(DISTINCT rc.routine_item_id)
      FROM public.routine_confirmations rc
      JOIN public.routine_items ri ON ri.id = rc.routine_item_id
      WHERE ri.elderly_id = p_elderly_id
        AND rc.confirmed_at::DATE = v_today
    ),
    'water_cups', COALESCE((
      SELECT cups FROM public.water_logs
      WHERE elderly_id = p_elderly_id AND date = v_today
    ), 0),
    'water_goal', COALESCE((
      SELECT goal_cups FROM public.water_logs
      WHERE elderly_id = p_elderly_id AND date = v_today
    ), 8),
    'next_appointment', (
      SELECT json_build_object(
        'specialty', specialty,
        'doctor_name', doctor_name,
        'date_time', date_time,
        'location', location
      )
      FROM public.appointments
      WHERE elderly_id = p_elderly_id
        AND status = 'scheduled'
        AND date_time > NOW()
      ORDER BY date_time ASC
      LIMIT 1
    ),
    'recent_emergencies', (
      SELECT COUNT(*) FROM public.emergencies
      WHERE elderly_id = p_elderly_id
        AND created_at > NOW() - INTERVAL '24 hours'
    )
  ) INTO v_result;

  RETURN v_result;
END;
$$;
