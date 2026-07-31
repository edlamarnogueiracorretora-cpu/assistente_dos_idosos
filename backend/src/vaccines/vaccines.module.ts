// ── vaccines.dto.ts ───────────────────────────────────────────────────────────
import { IsString, IsDateString, IsOptional } from 'class-validator';

export class CreateVaccineDto {
  @IsString() elderlyId: string;
  @IsString() name: string;
  @IsDateString() appliedAt: string;
  @IsOptional() @IsDateString() nextDose?: string;
  @IsOptional() @IsString() notes?: string;
}

// ── vaccines.service.ts ───────────────────────────────────────────────────────
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.module';
import { CreateVaccineDto } from './vaccines.dto';

@Injectable()
export class VaccinesService {
  constructor(private readonly prisma: PrismaService) {}

  create(dto: CreateVaccineDto) {
    return this.prisma.vaccine.create({
      data: {
        elderlyId: dto.elderlyId,
        name: dto.name,
        appliedAt: new Date(dto.appliedAt),
        nextDose: dto.nextDose ? new Date(dto.nextDose) : null,
        notes: dto.notes,
      },
    });
  }

  findByElderly(elderlyId: string) {
    return this.prisma.vaccine.findMany({
      where: { elderlyId },
      orderBy: { appliedAt: 'desc' },
    });
  }
}

// ── vaccines.controller.ts ────────────────────────────────────────────────────
import { Controller, Get, Post, Body, Query, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/jwt.guard';

@Controller('vaccines')
@UseGuards(JwtAuthGuard)
export class VaccinesController {
  constructor(private readonly service: VaccinesService) {}

  @Post()
  create(@Body() dto: CreateVaccineDto) {
    return this.service.create(dto);
  }

  @Get()
  findByElderly(@Query('elderlyId') elderlyId: string) {
    return this.service.findByElderly(elderlyId);
  }
}

// ── vaccines.module.ts ────────────────────────────────────────────────────────
import { Module } from '@nestjs/common';
import { PrismaModule } from '../common/prisma.module';

@Module({
  imports: [PrismaModule],
  controllers: [VaccinesController],
  providers: [VaccinesService],
})
export class VaccinesModule {}
