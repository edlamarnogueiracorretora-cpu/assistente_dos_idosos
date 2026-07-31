// Supabase Edge Function: ai-chat
// Deploy: supabase functions deploy ai-chat
// Runtime: Deno

import { serve } from 'https://deno.land/std@0.208.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Content-Type': 'application/json',
}

interface ChatRequest {
  elderly_id: string
  message: string
}

serve(async (req) => {
  // Preflight CORS
  if (req.method === 'OPTIONS') {
    return new Response(null, { headers: CORS })
  }

  try {
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) {
      return new Response(JSON.stringify({ error: 'Unauthorized' }), {
        status: 401, headers: CORS,
      })
    }

    const { elderly_id, message }: ChatRequest = await req.json()

    if (!elderly_id || !message?.trim()) {
      return new Response(JSON.stringify({ error: 'elderly_id and message are required' }), {
        status: 400, headers: CORS,
      })
    }

    // Cliente com token do usuário — respeita RLS
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } }
    )

    // Contexto do idoso
    const [elderlyRes, medsRes, apptsRes, historyRes] = await Promise.all([
      supabase.from('elderly').select('name, birth_date, notes').eq('id', elderly_id).single(),
      supabase.from('medications').select('name, dose, times').eq('elderly_id', elderly_id).eq('active', true).limit(5),
      supabase.from('appointments').select('specialty, doctor_name, date_time').eq('elderly_id', elderly_id).eq('status', 'scheduled').gte('date_time', new Date().toISOString()).order('date_time').limit(3),
      supabase.from('chat_messages').select('role, content').eq('elderly_id', elderly_id).order('created_at', { ascending: false }).limit(8),
    ])

    const elderly = elderlyRes.data
    const medications = medsRes.data ?? []
    const appointments = apptsRes.data ?? []
    const history = (historyRes.data ?? []).reverse()

    const openaiKey = Deno.env.get('OPENAI_API_KEY')
    let response: string
    let tokensUsed: number | undefined

    if (openaiKey) {
      const systemPrompt = buildSystemPrompt(elderly, medications, appointments)
      const messages = [
        { role: 'system', content: systemPrompt },
        ...history.map((m: { role: string; content: string }) => ({ role: m.role, content: m.content })),
        { role: 'user', content: message.trim() },
      ]

      const aiRes = await fetch('https://api.openai.com/v1/chat/completions', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${openaiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          model: Deno.env.get('OPENAI_MODEL') ?? 'gpt-4o-mini',
          messages,
          max_tokens: 350,
          temperature: 0.65,
        }),
      })

      if (aiRes.ok) {
        const aiData = await aiRes.json()
        response = aiData.choices?.[0]?.message?.content ?? buildOfflineResponse(message, elderly, medications, appointments)
        tokensUsed = aiData.usage?.total_tokens
      } else {
        console.error('OpenAI error:', aiRes.status, await aiRes.text())
        response = buildOfflineResponse(message, elderly, medications, appointments)
      }
    } else {
      response = buildOfflineResponse(message, elderly, medications, appointments)
    }

    // Salva no histórico (sem aguardar — fire and forget)
    supabase.from('chat_messages').insert([
      { elderly_id, role: 'user', content: message.trim(), user_id: null },
      { elderly_id, role: 'assistant', content: response, tokens_used: tokensUsed },
    ]).then(() => {}).catch(console.error)

    return new Response(JSON.stringify({ response, offline: !openaiKey }), { headers: CORS })

  } catch (err) {
    console.error('ai-chat error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), {
      status: 500, headers: CORS,
    })
  }
})

function buildSystemPrompt(elderly: Record<string, string> | null, meds: Record<string, unknown>[], appts: Record<string, unknown>[]): string {
  const name = elderly?.name ?? 'o(a) idoso(a)'
  const medStr = meds.length
    ? meds.map((m) => `${m.name} (${m.dose}) às ${(m.times as string[]).join(', ')}`).join('; ')
    : 'nenhum cadastrado'
  const apptStr = appts.length
    ? appts.map((a) => {
        const d = new Date(a.date_time as string)
        return `${a.specialty} com ${a.doctor_name} em ${d.toLocaleDateString('pt-BR')} às ${d.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' })}`
      }).join('; ')
    : 'nenhuma agendada'

  return `Você é uma assistente de saúde gentil para ${name}.

MEDICAMENTOS: ${medStr}
CONSULTAS FUTURAS: ${apptStr}
${elderly?.notes ? `OBSERVAÇÕES: ${elderly.notes}` : ''}

REGRAS ABSOLUTAS:
1. Responda SEMPRE em português do Brasil
2. Seja gentil, clara e respeitosa — nunca infantilize
3. Respostas curtas (máximo 3 frases)
4. NUNCA diagnostique doenças ou sugira medicamentos
5. Em emergência: oriente o botão SOS vermelho ou ligue 192 (SAMU)
6. Não invente informações — se não souber, diga que não sabe`
}

function buildOfflineResponse(
  message: string,
  elderly: Record<string, string> | null,
  meds: Record<string, unknown>[],
  appts: Record<string, unknown>[]
): string {
  const m = message.toLowerCase()
  const name = elderly?.name?.split(' ')[0] ?? ''

  if (m.includes('remédio') || m.includes('medicamento')) {
    if (!meds.length) return 'Não há medicamentos cadastrados. Peça ao seu familiar para cadastrar.'
    const med = meds[0]
    return `${name ? name + ', seu' : 'Seu'} próximo medicamento é ${med.name} (${med.dose}) às ${(med.times as string[])[0]}.`
  }

  if (m.includes('consulta') || m.includes('médico') || m.includes('doutor')) {
    if (!appts.length) return 'Não há consultas agendadas no momento.'
    const a = appts[0]
    const d = new Date(a.date_time as string)
    return `Sua consulta com ${a.doctor_name} (${a.specialty}) é em ${d.toLocaleDateString('pt-BR')} às ${d.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' })}.`
  }

  if (m.includes('água') || m.includes('hidratar') || m.includes('beber')) {
    return 'Lembre de beber água regularmente! A meta diária é de 8 copos.'
  }

  if (m.includes('ajuda') || m.includes('socorro') || m.includes('emergência') || m.includes('mal')) {
    return 'Use o botão vermelho "Pedir Ajuda" na tela inicial, ou ligue 192 (SAMU) para emergências médicas.'
  }

  if (m.includes('bom dia') || m.includes('boa tarde') || m.includes('boa noite') || m.includes('olá') || m.includes('oi')) {
    const hour = new Date().getHours()
    const greeting = hour < 12 ? 'Bom dia' : hour < 18 ? 'Boa tarde' : 'Boa noite'
    return `${greeting}${name ? ', ' + name : ''}! Estou aqui para ajudar com medicamentos, consultas e sua rotina.`
  }

  return `Entendi${name ? ', ' + name : ''}! Posso ajudar com informações sobre seus medicamentos, consultas e rotina diária.`
}
