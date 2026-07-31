import {
  Injectable, ConflictException, UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../common/prisma.module';
import { RegisterDto, LoginDto } from './auth.dto';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
  ) {}

  async register(dto: RegisterDto) {
    const exists = await this.prisma.user.findUnique({
      where: { email: dto.email.toLowerCase() },
    });
    if (exists) {
      throw new ConflictException('Este e-mail já está cadastrado. Tente fazer login.');
    }

    const roleMap: Record<string, 'FAMILY' | 'CAREGIVER' | 'ELDERLY'> = {
      family: 'FAMILY',
      caregiver: 'CAREGIVER',
      elderly: 'ELDERLY',
    };

    const hashed = await bcrypt.hash(dto.password, 12);
    const user = await this.prisma.user.create({
      data: {
        name: dto.name.trim(),
        email: dto.email.toLowerCase().trim(),
        password: hashed,
        phone: dto.phone?.trim(),
        role: roleMap[dto.role ?? 'family'] ?? 'FAMILY',
      },
    });

    return { message: 'Conta criada com sucesso.', userId: user.id };
  }

  async login(dto: LoginDto) {
    const user = await this.prisma.user.findUnique({
      where: { email: dto.email.toLowerCase() },
    });

    const valid = user && await bcrypt.compare(dto.password, user.password);
    if (!valid) {
      throw new UnauthorizedException('E-mail ou senha incorretos.');
    }

    const token = this.jwt.sign({ sub: user.id, role: user.role });

    return {
      token,
      user: { id: user.id, name: user.name, email: user.email, role: user.role },
    };
  }
}
