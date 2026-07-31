// ── appointments.dto.ts ───────────────────────────────────────────────────────
import { IsString, IsDateString, IsOptional } from 'class-validator';

export class CreateAppointmentDto {
  @IsString() elderlyId: string;
  @IsString() specialty: string;
  @IsString() doctorName: string;
  @IsString() location: string;
  @IsDateString() dateTime: string;
  @IsOptional() @IsString() notes?: string;
}

// ── appointments.service.ts ───────────────────────────────────────────────────
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.module';
import { CreateAppointmentDto } from './appointments.dto';

@Injectable()
export class AppointmentsService {
  constructor(private readonly prisma: PrismaService) {}

  create(dto: CreateAppointmentDto) {
    return this.prisma.appointment.create({
      data: { ...dto, dateTime: new Date(dto.dateTime) },
    });
  }

  findByElderly(elderlyId: string) {
    return this.prisma.appointment.findMany({
      where: { elderlyId },
      orderBy: { dateTime: 'asc' },
    });
  }
}

// ── appointments.controller.ts ────────────────────────────────────────────────
import { Controller, Get, Post, Body, Query, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/jwt.guard';

@Controller('appointments')
@UseGuards(JwtAuthGuard)
export class AppointmentsController {
  constructor(private readonly service: AppointmentsService) {}

  @Post()
  create(@Body() dto: CreateAppointmentDto) {
    return this.service.create(dto);
  }

  @Get()
  findByElderly(@Query('elderlyId') elderlyId: string) {
    return this.service.findByElderly(elderlyId);
  }
}

// ── appointments.module.ts ────────────────────────────────────────────────────
import { Module } from '@nestjs/common';
import { PrismaModule } from '../common/prisma.module';

@Module({
  imports: [PrismaModule],
  controllers: [AppointmentsController],
  providers: [AppointmentsService],
})
export class AppointmentsModule {}
