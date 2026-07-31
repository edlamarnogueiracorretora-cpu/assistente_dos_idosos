// ── auth.dto.ts ───────────────────────────────────────────────────────────────
import {
  IsEmail, IsString, MinLength, IsOptional, IsIn
} from 'class-validator';

export class RegisterDto {
  @IsString() name: string;
  @IsEmail({}, { message: 'E-mail inválido' }) email: string;
  @IsString() @MinLength(6, { message: 'A senha deve ter pelo menos 6 caracteres' }) password: string;
  @IsOptional() @IsString() phone?: string;
  @IsOptional() @IsIn(['family', 'caregiver', 'elderly']) role?: string;
}

export class LoginDto {
  @IsEmail({}, { message: 'E-mail inválido' }) email: string;
  @IsString() password: string;
}
