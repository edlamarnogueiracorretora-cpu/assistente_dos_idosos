// ── emergency.dto.ts ──────────────────────────────────────────────────────────
import { IsString } from 'class-validator';

export class TriggerEmergencyDto {
  @IsString() elderlyId: string;
}

// ── emergency.service.ts ──────────────────────────────────────────────────────
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.module';
import { TriggerEmergencyDto } from './emergency.dto';

@Injectable()
export class EmergencyService {
  constructor(private readonly prisma: PrismaService) {}

  async trigger(dto: TriggerEmergencyDto) {
    // Registra a ocorrência
    const emergency = await this.prisma.emergency.create({
      data: { elderlyId: dto.elderlyId },
    });

    // Busca familiares/cuidadores vinculados que recebem alertas
    const links = await this.prisma.elderlyUser.findMany({
      where: { elderlyId: dto.elderlyId, receiveAlerts: true },
      include: { user: true },
    });

    // Aqui você integraria Firebase Cloud Messaging, SMS, WhatsApp, etc.
    // Por ora, apenas registra e retorna os contatos notificados.
    const notified = links.map((l) => ({
      name: l.user.name,
      email: l.user.email,
      phone: l.user.phone,
    }));

    console.log(`🚨 SOS acionado para idoso ${dto.elderlyId}`);
    console.log(`   Notificados: ${notified.map((n) => n.name).join(', ') || 'nenhum'}`);

    return {
      message: 'Pedido de ajuda registrado. Familiares notificados.',
      emergencyId: emergency.id,
      notified,
    };
  }
}

// ── emergency.controller.ts ───────────────────────────────────────────────────
import { Controller, Post, Body, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/jwt.guard';

@Controller('emergency')
@UseGuards(JwtAuthGuard)
export class EmergencyController {
  constructor(private readonly service: EmergencyService) {}

  // POST /api/emergency
  @Post()
  trigger(@Body() dto: TriggerEmergencyDto) {
    return this.service.trigger(dto);
  }
}

// ── emergency.module.ts ───────────────────────────────────────────────────────
import { Module } from '@nestjs/common';
import { PrismaModule } from '../common/prisma.module';

@Module({
  imports: [PrismaModule],
  controllers: [EmergencyController],
  providers: [EmergencyService],
})
export class EmergencyModule {}
