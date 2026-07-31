import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('🌱 Populando banco de dados...');

  const password = await bcrypt.hash('123456', 12);

  // Usuário familiar
  const family = await prisma.user.upsert({
    where: { email: 'familia@exemplo.com' },
    update: {},
    create: {
      name: 'Ana Silva',
      email: 'familia@exemplo.com',
      password,
      phone: '31999990001',
      role: 'FAMILY',
    },
  });

  // Idoso
  const elderly = await prisma.elderly.upsert({
    where: { id: 'elderly-seed-001' },
    update: {},
    create: {
      id: 'elderly-seed-001',
      name: 'João Silva',
      birthDate: new Date('1945-03-15'),
      createdBy: family.id,
    },
  });

  // Medicamentos
  await prisma.medication.createMany({
    skipDuplicates: true,
    data: [
      {
        elderlyId: elderly.id,
        name: 'Vitamina D',
        dose: '1 cápsula',
        frequency: 'Todos os dias',
        times: ['09:00'],
      },
      {
        elderlyId: elderly.id,
        name: 'Losartana 50mg',
        dose: '1 comprimido',
        frequency: 'Todos os dias',
        times: ['12:00'],
      },
    ],
  });

  // Rotina
  await prisma.routineItem.createMany({
    skipDuplicates: true,
    data: [
      { elderlyId: elderly.id, title: 'Café da manhã', subtitle: 'Não pular', time: '07:30', category: 'food' },
      { elderlyId: elderly.id, title: 'Vitamina D', subtitle: '1 cápsula com água', time: '09:00', category: 'medicine' },
      { elderlyId: elderly.id, title: 'Caminhada leve', subtitle: '15 minutos', time: '10:00', category: 'exercise' },
      { elderlyId: elderly.id, title: 'Losartana 50mg', subtitle: '1 comprimido', time: '12:00', category: 'medicine' },
      { elderlyId: elderly.id, title: 'Almoço', subtitle: 'Dieta conforme nutricionista', time: '12:30', category: 'food' },
      { elderlyId: elderly.id, title: 'Jantar', subtitle: 'Refeição leve', time: '18:30', category: 'food' },
      { elderlyId: elderly.id, title: 'Hora de dormir', subtitle: 'Evitar telas 30 min antes', time: '22:00', category: 'sleep' },
    ],
  });

  // Vacinas
  await prisma.vaccine.createMany({
    skipDuplicates: true,
    data: [
      { elderlyId: elderly.id, name: 'COVID-19 — Reforço', appliedAt: new Date('2024-05-15'), notes: 'Conforme orientação médica' },
      { elderlyId: elderly.id, name: 'Gripe (Influenza)', appliedAt: new Date('2025-04-01'), nextDose: new Date('2026-04-01') },
    ],
  });

  // Consulta
  await prisma.appointment.create({
    data: {
      elderlyId: elderly.id,
      specialty: 'Cardiologista',
      doctorName: 'Dr. Marcos',
      location: 'Clínica São Lucas',
      dateTime: new Date(Date.now() + 5 * 60 * 60 * 1000), // daqui 5h
    },
  });

  console.log('✅ Seed concluído!');
  console.log('');
  console.log('👤 Login de teste:');
  console.log('   E-mail:  familia@exemplo.com');
  console.log('   Senha:   123456');
}

main()
  .catch(console.error)
  .finally(() => prisma.$disconnect());
