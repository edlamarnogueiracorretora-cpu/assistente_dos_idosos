-- ============================================================
-- 001_seed.sql
-- Dados de desenvolvimento
-- Usuário de teste: familia@teste.com / senha: 123456
-- ============================================================

DO $$
DECLARE
  v_user_id    UUID;
  v_elderly_id UUID := 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'::UUID;
BEGIN
  -- Verifica se já existe
  SELECT id INTO v_user_id
  FROM auth.users WHERE email = 'familia@teste.com';

  IF v_user_id IS NULL THEN
    -- Cria usuário (Supabase Auth)
    v_user_id := uuid_generate_v4();
    INSERT INTO auth.users (
      id, instance_id, aud, role, email,
      encrypted_password, email_confirmed_at,
      raw_user_meta_data, raw_app_meta_data,
      created_at, updated_at,
      confirmation_token, recovery_token
    ) VALUES (
      v_user_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated', 'authenticated',
      'familia@teste.com',
      crypt('123456', gen_salt('bf', 10)),
      NOW(),
      '{"name": "Ana Silva", "role": "family", "phone": "31999990001"}'::jsonb,
      '{"provider": "email", "providers": ["email"]}'::jsonb,
      NOW(), NOW(), '', ''
    );
  END IF;

  -- Idoso
  INSERT INTO public.elderly (id, name, birth_date, created_by, notes)
  VALUES (
    v_elderly_id,
    'João Silva',
    '1945-03-15',
    v_user_id,
    'Hipertenso. Alérgico à dipirona.'
  ) ON CONFLICT (id) DO NOTHING;

  -- Medicamentos
  INSERT INTO public.medications (elderly_id, name, dose, frequency, times, notes) VALUES
    (v_elderly_id, 'Vitamina D',     '1 cápsula',    'Todos os dias',  ARRAY['09:00'],          'Tomar com água'),
    (v_elderly_id, 'Losartana 50mg', '1 comprimido', 'Todos os dias',  ARRAY['12:00'],          'Tomar antes do almoço'),
    (v_elderly_id, 'Atenolol 25mg',  '1 comprimido', 'Todos os dias',  ARRAY['08:00', '20:00'], 'Pressão arterial')
  ON CONFLICT DO NOTHING;

  -- Rotina
  INSERT INTO public.routine_items (elderly_id, title, subtitle, time, category, sort_order) VALUES
    (v_elderly_id, 'Café da manhã',   'Não pular — orientação médica',  '07:30', 'food',     1),
    (v_elderly_id, 'Atenolol 25mg',   '1 comprimido com água',          '08:00', 'medicine', 2),
    (v_elderly_id, 'Vitamina D',      '1 cápsula com água',             '09:00', 'medicine', 3),
    (v_elderly_id, 'Caminhada leve',  '15 minutos ao ar livre',         '10:00', 'exercise', 4),
    (v_elderly_id, 'Losartana 50mg',  '1 comprimido com água',          '12:00', 'medicine', 5),
    (v_elderly_id, 'Almoço',          'Dieta conforme nutricionista',   '12:30', 'food',     6),
    (v_elderly_id, 'Descanso',        'Repouso após almoço',            '13:30', 'activity', 7),
    (v_elderly_id, 'Jantar',          'Refeição leve',                  '18:30', 'food',     8),
    (v_elderly_id, 'Atenolol 25mg',   '1 comprimido com água',          '20:00', 'medicine', 9),
    (v_elderly_id, 'Hora de dormir',  'Evitar telas 30 min antes',      '22:00', 'sleep',    10)
  ON CONFLICT DO NOTHING;

  -- Hidratação inicial
  INSERT INTO public.water_logs (elderly_id, cups, goal_cups, date)
  VALUES (v_elderly_id, 0, 8, CURRENT_DATE)
  ON CONFLICT (elderly_id, date) DO NOTHING;

  -- Vacinas
  INSERT INTO public.vaccines (elderly_id, name, applied_at, next_dose, notes) VALUES
    (v_elderly_id, 'COVID-19 — Reforço Bivalente', '2024-05-15', NULL,         'Conforme orientação médica'),
    (v_elderly_id, 'Gripe (Influenza)',              '2025-04-01', '2026-04-01', 'Vacina anual'),
    (v_elderly_id, 'Pneumocócica 23V',               '2023-06-10', NULL,         'Dose única — protege por 5 anos')
  ON CONFLICT DO NOTHING;

  -- Consultas
  INSERT INTO public.appointments (elderly_id, specialty, doctor_name, location, date_time, notes) VALUES
    (v_elderly_id, 'Cardiologista',  'Dr. Marcos Oliveira', 'Clínica São Lucas — Sala 204', NOW() + INTERVAL '2 days',  'Levar exames de sangue'),
    (v_elderly_id, 'Oftalmologista', 'Dra. Ana Ferreira',   'Hospital Central — 3º andar',  NOW() + INTERVAL '14 days', 'Revisão de óculos')
  ON CONFLICT DO NOTHING;

  RAISE NOTICE '==============================================';
  RAISE NOTICE 'SEED CONCLUÍDO';
  RAISE NOTICE 'Email: familia@teste.com';
  RAISE NOTICE 'Senha: 123456';
  RAISE NOTICE 'Elderly ID: %', v_elderly_id;
  RAISE NOTICE '==============================================';
END;
$$;
