// ── routine.dto.ts ────────────────────────────────────────────────────────────
import { IsString, IsNumber, IsOptional } from 'class-validator';

export class ConfirmRoutineDto {
  @IsString() itemId: string;
}

export class WaterLogDto {
  @IsString() elderlyId: string;
  @IsNumber() cups: number;
  @IsOptional() @IsNumber() goalCups?: number;
}

// ── routine.service.ts ────────────────────────────────────────────────────────
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.module';
import { ConfirmRoutineDto, WaterLogDto } from './routine.dto';

@Injectable()
export class RoutineService {
  constructor(private readonly prisma: PrismaService) {}

  async getToday(elderlyId: string) {
    const items = await this.prisma.routineItem.findMany({
      where: { elderlyId, active: true },
      orderBy: { time: 'asc' },
    });

    const today = new Date();
    today.setHours(0, 0, 0, 0);

    return Promise.all(items.map(async (item) => {
      const done = await this.prisma.routineConfirmation.findFirst({
        where: { routineItemId: item.id, date: { gte: today } },
      });
      return { ...item, done: !!done };
    }));
  }

  async confirm(dto: ConfirmRoutineDto) {
    return this.prisma.routineConfirmation.create({
      data: { routineItemId: dto.itemId },
    });
  }

  async logWater(dto: WaterLogDto) {
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    const existing = await this.prisma.waterLog.findFirst({
      where: { elderlyId: dto.elderlyId, date: { gte: today } },
    });

    if (existing) {
      return this.prisma.waterLog.update({
        where: { id: existing.id },
        data: { cups: dto.cups, goalCups: dto.goalCups ?? existing.goalCups },
      });
    }

    return this.prisma.waterLog.create({
      data: {
        elderlyId: dto.elderlyId,
        cups: dto.cups,
        goalCups: dto.goalCups ?? 8,
      },
    });
  }

  async getWaterToday(elderlyId: string) {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    return this.prisma.waterLog.findFirst({
      where: { elderlyId, date: { gte: today } },
    });
  }
}

// ── routine.controller.ts ─────────────────────────────────────────────────────
import { Controller, Get, Post, Body, Query, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/jwt.guard';

@Controller('routine')
@UseGuards(JwtAuthGuard)
export class RoutineController {
  constructor(private readonly service: RoutineService) {}

  // GET /api/routine/today?elderlyId=xxx
  @Get('today')
  getToday(@Query('elderlyId') elderlyId: string) {
    return this.service.getToday(elderlyId);
  }

  // POST /api/routine/confirm
  @Post('confirm')
  confirm(@Body() dto: ConfirmRoutineDto) {
    return this.service.confirm(dto);
  }

  // POST /api/routine/water
  @Post('water')
  logWater(@Body() dto: WaterLogDto) {
    return this.service.logWater(dto);
  }

  // GET /api/routine/water?elderlyId=xxx
  @Get('water')
  getWater(@Query('elderlyId') elderlyId: string) {
    return this.service.getWaterToday(elderlyId);
  }
}

// ── routine.module.ts ─────────────────────────────────────────────────────────
import { Module } from '@nestjs/common';
import { PrismaModule } from '../common/prisma.module';

@Module({
  imports: [PrismaModule],
  controllers: [RoutineController],
  providers: [RoutineService],
})
export class RoutineModule {}
