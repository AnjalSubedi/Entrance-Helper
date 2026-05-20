import { IsEmail, IsNotEmpty, IsString, Length, IsEnum } from 'class-validator';

export class VerifyOtpDto {
  @IsEmail({}, { message: 'Please enter a valid email address' })
  email: string;

  @IsString()
  @Length(6, 6, { message: 'OTP must be exactly 6 digits' })
  code: string;

  @IsEnum(['REGISTER', 'RESET_PASSWORD'], { message: 'Purpose must be REGISTER or RESET_PASSWORD' })
  purpose: 'REGISTER' | 'RESET_PASSWORD';
}
