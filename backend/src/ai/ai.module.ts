// ── ai.dto.ts ─────────────────────────────────────────────────────────────────
import { IsString } from 'class-validator';

export class ChatDto {
  @IsString() elderlyId: string;
  @IsString() message: string;
}

// ── ai.service.ts ─────────────────────────────────────────────────────────────
import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../common/prisma.module';
import { ChatDto } from './ai.dto';

@Injectable()
export class AiService {
  private openai: any = null;

  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
  ) {
    const apiKey = this.config.get<string>('OPENAI_API_KEY');
    if (apiKey) {
      try {
        const { OpenAI } = require('openai');
        this.openai = new OpenAI({ apiKey });
      } catch {
        console.warn('⚠️  OpenAI não disponível. Usando modo offline.');
      }
    } else {
      console.info('ℹ️  OPENAI_API_KEY não configurada. Usando respostas pré-definidas.');
    }
  }

  async chat(dto: ChatDto): Promise<{ response: string }> {
    // Busca contexto do idoso
    const elderly = await this.prisma.elderly.findUnique({
      where: { id: dto.elderlyId },
      include: {
        medications: { where: { active: true }, take: 5 },
        appointments: { orderBy: { dateTime: 'asc' }, take: 3 },
        routineItems: { where: { active: true } },
      },
    });

    // Se não houver chave OpenAI, usa respostas pré-definidas
    if (!this.openai) {
      return { response: this.offlineResponse(dto.message, elderly) };
    }

    // Monta histórico das últimas 10 mensagens
    const history = await this.prisma.chatMessage.findMany({
      where: { elderlyId: dto.elderlyId },
      orderBy: { createdAt: 'desc' },
      take: 10,
    });

    const systemPrompt = this.buildSystemPrompt(elderly);
    const messages = [
      { role: 'system', content: systemPrompt },
      ...history.reverse().map((m) => ({ role: m.role as any, content: m.content })),
      { role: 'user', content: dto.message },
    ];

    try {
      const model = this.config.get<string>('OPENAI_MODEL') || 'gpt-4o-mini';
      const completion = await this.openai.chat.completions.create({
        model,
        messages,
        max_tokens: 300,
        temperature: 0.7,
      });

      const response = completion.choices[0].message.content || 'Desculpe, não entendi.';

      // Salva histórico
      await this.prisma.chatMessage.createMany({
        data: [
          { elderlyId: dto.elderlyId, role: 'user', content: dto.message },
          { elderlyId: dto.elderlyId, role: 'assistant', content: response },
        ],
      });

      return { response };
    } catch (err) {
      console.error('Erro OpenAI:', err.message);
      return { response: this.offlineResponse(dto.message, elderly) };
    }
  }

  private buildSystemPrompt(elderly: any): string {
    if (!elderly) return `Você é uma assistente gentil para idosos. Responda sempre em português, de forma simples e respeitosa. Nunca faça diagnósticos médicos.`;

    const meds = elderly.medications?.map((m: any) => `${m.name} às ${m.times.join(', ')}`).join('; ') || 'nenhum';
    const appts = elderly.appointments?.map((a: any) => {
      const d = new Date(a.dateTime);
      return `${a.specialty} com ${a.doctorName} em ${d.toLocaleDateString('pt-BR')} às ${d.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' })}`;
    }).join('; ') || 'nenhuma';

    return `Você é uma assistente inteligente e gentil para ${elderly.name}, um(a) idoso(a).

INFORMAÇÕES DO USUÁRIO:
- Nome: ${elderly.name}
- Medicamentos: ${meds}
- Próximas consultas: ${appts}

REGRAS ABSOLUTAS:
1. Sempre responda em português do Brasil, de forma simples e clara.
2. Seja gentil, paciente e respeitosa. Nunca infantilize.
3. JAMAIS faça diagnósticos médicos ou recomende medicamentos.
4. Se houver emergência, oriente a usar o botão SOS ou ligar 192 (SAMU).
5. Respostas curtas (máximo 3 frases).`;
  }

  private offlineResponse(message: string, elderly: any): string {
    const msg = message.toLowerCase();
    const name = elderly?.name?.split(' ')[0] || '';

    if (msg.includes('remédio') || msg.includes('medicamento')) {
      const meds = elderly?.medications?.[0];
      if (meds) return `${name ? name + ', seu' : 'Seu'} próximo medicamento é ${meds.name} (${meds.dose}) às ${meds.times[0]}.`;
      return 'Não encontrei medicamentos cadastrados. Verifique com seu familiar.';
    }
    if (msg.includes('consulta')) {
      const appt = elderly?.appointments?.[0];
      if (appt) {
        const d = new Date(appt.dateTime);
        return `Sua consulta com ${appt.doctorName} (${appt.specialty}) é em ${d.toLocaleDateString('pt-BR')} às ${d.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' })}.`;
      }
      return 'Não há consultas agendadas no momento.';
    }
    if (msg.includes('água') || msg.includes('hidrata')) {
      return 'Lembre de beber água regularmente! A meta é 8 copos por dia.';
    }
    if (msg.includes('ajuda') || msg.includes('socorro') || msg.includes('emergência')) {
      return 'Se for uma emergência, use o botão vermelho "Pedir Ajuda" na tela inicial ou ligue 192 (SAMU).';
    }
    if (msg.includes('bom dia') || msg.includes('olá') || msg.includes('oi')) {
      return `Olá${name ? ', ' + name : ''}! Estou aqui para ajudar. Pode me perguntar sobre seus remédios, consultas ou rotina.`;
    }
    return `Entendi, ${name || 'olá'}! Posso ajudar com informações sobre seus medicamentos, consultas e rotina diária.`;
  }
}

// ── ai.controller.ts ──────────────────────────────────────────────────────────
import { Controller, Post, Body, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/jwt.guard';

@Controller('ai')
@UseGuards(JwtAuthGuard)
export class AiController {
  constructor(private readonly service: AiService) {}

  // POST /api/ai/chat
  @Post('chat')
  chat(@Body() dto: ChatDto) {
    return this.service.chat(dto);
  }
}

// ── ai.module.ts ──────────────────────────────────────────────────────────────
import { Module } from '@nestjs/common';
import { PrismaModule } from '../common/prisma.module';

@Module({
  imports: [PrismaModule],
  controllers: [AiController],
  providers: [AiService],
})
export class AiModule {}
