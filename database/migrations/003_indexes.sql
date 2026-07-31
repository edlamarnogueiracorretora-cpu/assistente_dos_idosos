-- ============================================================
-- 003_indexes.sql
-- Índices para performance
-- ============================================================

-- profiles
CREATE INDEX idx_profiles_role ON public.profiles(role);

-- elderly
CREATE INDEX idx_elderly_created_by ON public.elderly(created_by);

-- elderly_users
CREATE INDEX idx_elderly_users_user_id   ON public.elderly_users(user_id);
CREATE INDEX idx_elderly_users_elderly_id ON public.elderly_users(elderly_id);

-- medications
CREATE INDEX idx_medications_elderly_id ON public.medications(elderly_id);
CREATE INDEX idx_medications_active     ON public.medications(elderly_id, active)
  WHERE active = TRUE;

-- medication_confirmations
CREATE INDEX idx_med_conf_medication_id  ON public.medication_confirmations(medication_id);
CREATE INDEX idx_med_conf_confirmed_at   ON public.medication_confirmations(confirmed_at DESC);
-- Consulta frequente: confirmações de hoje
CREATE INDEX idx_med_conf_today ON public.medication_confirmations(medication_id, confirmed_at)
  WHERE confirmed_at >= CURRENT_DATE;

-- routine_items
CREATE INDEX idx_routine_items_elderly_id ON public.routine_items(elderly_id);
CREATE INDEX idx_routine_items_active     ON public.routine_items(elderly_id, active, sort_order)
  WHERE active = TRUE;

-- routine_confirmations
CREATE INDEX idx_routine_conf_item_id    ON public.routine_confirmations(routine_item_id);
CREATE INDEX idx_routine_conf_today      ON public.routine_confirmations(routine_item_id, confirmed_at)
  WHERE confirmed_at >= CURRENT_DATE;

-- water_logs
CREATE INDEX idx_water_logs_elderly_date ON public.water_logs(elderly_id, date DESC);

-- vaccines
CREATE INDEX idx_vaccines_elderly_id ON public.vaccines(elderly_id);
CREATE INDEX idx_vaccines_applied_at ON public.vaccines(elderly_id, applied_at DESC);

-- appointments
CREATE INDEX idx_appointments_elderly_id  ON public.appointments(elderly_id);
CREATE INDEX idx_appointments_date_time   ON public.appointments(elderly_id, date_time ASC)
  WHERE status = 'scheduled';

-- emergencies
CREATE INDEX idx_emergencies_elderly_id ON public.emergencies(elderly_id);
CREATE INDEX idx_emergencies_created_at ON public.emergencies(created_at DESC);

-- chat_messages
CREATE INDEX idx_chat_messages_elderly_id ON public.chat_messages(elderly_id, created_at DESC);

-- notifications_log
CREATE INDEX idx_notif_log_user_id    ON public.notifications_log(user_id, sent_at DESC);
CREATE INDEX idx_notif_log_elderly_id ON public.notifications_log(elderly_id, sent_at DESC);
