import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ThrottlerModule } from '@nestjs/throttler';
import { PrismaModule } from './common/prisma.module';
import { AuthModule } from './auth/auth.module';
import { MedicationsModule } from './medications/medications.module';
import { RoutineModule } from './routine/routine.module';
import { VaccinesModule } from './vaccines/vaccines.module';
import { AppointmentsModule } from './appointments/appointments.module';
import { EmergencyModule } from './emergency/emergency.module';
import { AiModule } from './ai/ai.module';

@Module({
  imports: [
    // Carrega .env automaticamente
    ConfigModule.forRoot({ isGlobal: true }),

    // Rate limiting: 60 requisições por minuto por IP
    ThrottlerModule.forRoot([{ ttl: 60000, limit: 60 }]),

    PrismaModule,
    AuthModule,
    MedicationsModule,
    RoutineModule,
    VaccinesModule,
    AppointmentsModule,
    EmergencyModule,
    AiModule,
  ],
})
export class AppModule {}
