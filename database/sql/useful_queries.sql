-- ============================================================
-- useful_queries.sql
-- Queries úteis para manutenção e diagnóstico
-- ============================================================

-- Resumo do dia de um idoso
SELECT public.fn_daily_summary('ELDERLY_ID_AQUI');

-- Listagem de todos os idosos e seus responsáveis
SELECT
  e.name AS idoso,
  e.birth_date,
  p.name AS responsavel,
  p.email,
  p.role
FROM public.elderly e
JOIN public.profiles p ON p.id = e.created_by
ORDER BY e.created_at DESC;

-- Medicamentos não confirmados hoje
SELECT
  e.name AS idoso,
  m.name AS medicamento,
  m.times,
  m.dose
FROM public.medications m
JOIN public.elderly e ON e.id = m.elderly_id
WHERE m.active = TRUE
  AND NOT EXISTS (
    SELECT 1 FROM public.medication_confirmations mc
    WHERE mc.medication_id = m.id
      AND mc.confirmed_at::DATE = CURRENT_DATE
      AND mc.status = 'taken'
  )
ORDER BY e.name, m.name;

-- Histórico de emergências nas últimas 24h
SELECT
  e.name AS idoso,
  em.created_at,
  em.resolved_at,
  p.name AS acionado_por
FROM public.emergencies em
JOIN public.elderly e ON e.id = em.elderly_id
LEFT JOIN public.profiles p ON p.id = em.triggered_by
WHERE em.created_at > NOW() - INTERVAL '24 hours'
ORDER BY em.created_at DESC;

-- Usuários sem idoso vinculado
SELECT p.id, p.name, p.email, p.role, p.created_at
FROM public.profiles p
WHERE NOT EXISTS (
  SELECT 1 FROM public.elderly e WHERE e.created_by = p.id
  UNION ALL
  SELECT 1 FROM public.elderly_users eu WHERE eu.user_id = p.id
)
ORDER BY p.created_at DESC;

-- Estatísticas gerais
SELECT
  (SELECT COUNT(*) FROM auth.users)            AS total_usuarios,
  (SELECT COUNT(*) FROM public.elderly)         AS total_idosos,
  (SELECT COUNT(*) FROM public.medications WHERE active = TRUE) AS medicamentos_ativos,
  (SELECT COUNT(*) FROM public.emergencies WHERE created_at > NOW() - INTERVAL '7 days') AS emergencias_7_dias,
  (SELECT COUNT(*) FROM public.chat_messages WHERE created_at > NOW() - INTERVAL '7 days') AS mensagens_ia_7_dias;
