import { IsEmail, IsNotEmpty, IsString, MinLength, IsEnum, Matches } from 'class-validator';

export class RegisterDto {
  @IsString()
  @IsNotEmpty()
  name: string;

  @IsEmail({}, { message: 'Please enter a valid email address' })
  email: string;

  @IsString()
  @MinLength(6, { message: 'Password must be at least 6 characters long' })
  password: string;

  @IsString()
  @IsNotEmpty()
  confirmPassword: string;

  @IsEnum(['IOE', 'KU', 'BOTH'], { message: 'Target exam must be IOE, KU, or BOTH' })
  targetExam: 'IOE' | 'KU' | 'BOTH';
}
