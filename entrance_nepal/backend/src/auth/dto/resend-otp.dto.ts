import { IsEmail, IsEnum } from 'class-validator';

export class ResendOtpDto {
  @IsEmail({}, { message: 'Please enter a valid email address' })
  email: string;

  @IsEnum(['REGISTER', 'RESET_PASSWORD'], { message: 'Purpose must be REGISTER or RESET_PASSWORD' })
  purpose: 'REGISTER' | 'RESET_PASSWORD';
}
