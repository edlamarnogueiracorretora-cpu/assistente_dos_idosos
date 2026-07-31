// ── medications.dto.ts ────────────────────────────────────────────────────────
import { IsString, IsArray, IsOptional, IsIn } from 'class-validator';

export class CreateMedicationDto {
  @IsString() elderlyId: string;
  @IsString() name: string;
  @IsString() dose: string;
  @IsString() frequency: string;
  @IsArray() times: string[];
  @IsOptional() @IsString() notes?: string;
}

export class ConfirmMedicationDto {
  @IsString() medicationId: string;
  @IsIn(['taken', 'skipped', 'snoozed']) status: string;
}

// ── medications.service.ts ────────────────────────────────────────────────────
import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../common/prisma.module';
import { CreateMedicationDto, ConfirmMedicationDto } from './medications.dto';

@Injectable()
export class MedicationsService {
  constructor(private readonly prisma: PrismaService) {}

  async create(dto: CreateMedicationDto) {
    return this.prisma.medication.create({ data: dto });
  }

  async findByElderly(elderlyId: string) {
    const meds = await this.prisma.medication.findMany({
      where: { elderlyId, active: true },
      orderBy: { createdAt: 'asc' },
    });

    // Verifica quais foram confirmados hoje
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    return Promise.all(meds.map(async (med) => {
      const confirmation = await this.prisma.medicationConfirmation.findFirst({
        where: { medicationId: med.id, confirmedAt: { gte: today } },
        orderBy: { confirmedAt: 'desc' },
      });
      return { ...med, confirmed: confirmation?.status === 'taken', status: confirmation?.status };
    }));
  }

  async confirm(dto: ConfirmMedicationDto) {
    const med = await this.prisma.medication.findUnique({
      where: { id: dto.medicationId },
    });
    if (!med) throw new NotFoundException('Medicamento não encontrado.');

    return this.prisma.medicationConfirmation.create({
      data: { medicationId: dto.medicationId, status: dto.status },
    });
  }
}

// ── medications.controller.ts ─────────────────────────────────────────────────
import { Controller, Post, Get, Body, Param, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/jwt.guard';

@Controller('medications')
@UseGuards(JwtAuthGuard)
export class MedicationsController {
  constructor(private readonly service: MedicationsService) {}

  // POST /api/medications
  @Post()
  create(@Body() dto: CreateMedicationDto) {
    return this.service.create(dto);
  }

  // GET /api/medications/:elderlyId
  @Get(':elderlyId')
  findByElderly(@Param('elderlyId') elderlyId: string) {
    return this.service.findByElderly(elderlyId);
  }

  // POST /api/medications/confirmation
  @Post('confirmation')
  confirm(@Body() dto: ConfirmMedicationDto) {
    return this.service.confirm(dto);
  }
}

// ── medications.module.ts ─────────────────────────────────────────────────────
import { Module } from '@nestjs/common';
import { PrismaModule } from '../common/prisma.module';

@Module({
  imports: [PrismaModule],
  controllers: [MedicationsController],
  providers: [MedicationsService],
})
export class MedicationsModule {}
