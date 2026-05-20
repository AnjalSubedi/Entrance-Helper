import { Injectable, BadRequestException, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import { SupabaseService } from '../database/supabase.service';
import { EmailService } from '../email/email.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';
import { ForgotPasswordDto } from './dto/forgot-password.dto';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { RefreshDto } from './dto/refresh.dto';
import { ResendOtpDto } from './dto/resend-otp.dto';

@Injectable()
export class AuthService {
  constructor(
    private readonly supabaseService: SupabaseService,
    private readonly emailService: EmailService,
    private readonly jwtService: JwtService,
  ) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  private generate6DigitOtp(): string {
    return Math.floor(100000 + Math.random() * 900000).toString();
  }

  async register(dto: RegisterDto) {
    if (dto.password !== dto.confirmPassword) {
      throw new BadRequestException('Passwords do not match');
    }

    // Check if email already registered
    const { data: existingUser, error: findError } = await this.getClient()
      .from('users')
      .select('id, email, is_verified')
      .eq('email', dto.email)
      .maybeSingle();

    if (existingUser) {
      if (existingUser.is_verified) {
        throw new BadRequestException('Email is already registered and verified');
      } else {
        // If registered but not verified, let's delete or reuse, or simply update their info and send a new OTP.
        // For simplicity and security, we'll delete the unverified user and re-register them
        await this.getClient().from('users').delete().eq('id', existingUser.id);
      }
    }

    // Hash password (salt 12)
    const passwordHash = await bcrypt.hash(dto.password, 12);

    // Insert user
    const { data: user, error: insertError } = await this.getClient()
      .from('users')
      .insert({
        name: dto.name,
        email: dto.email,
        password_hash: passwordHash,
        is_verified: false,
        target_exam: dto.targetExam,
      })
      .select()
      .single();

    if (insertError || !user) {
      throw new BadRequestException('Failed to create account. Please try again.');
    }

    // Create user_wallet row
    const { error: walletError } = await this.getClient()
      .from('user_wallet')
      .insert({
        user_id: user.id,
        ioe_credits: 0,
        ku_credits: 0,
        combo_credits: 0,
      });

    if (walletError) {
      // Clean up user if wallet creation fails
      await this.getClient().from('users').delete().eq('id', user.id);
      throw new BadRequestException('Failed to initialize wallet.');
    }

    // Invalidate previous OTP codes
    await this.getClient()
      .from('otp_codes')
      .update({ used: true })
      .eq('email', dto.email)
      .eq('purpose', 'REGISTER');

    // Generate 6-digit OTP code & save to otp_codes
    const code = this.generate6DigitOtp();
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 mins expiry

    await this.getClient()
      .from('otp_codes')
      .insert({
        email: dto.email,
        code,
        purpose: 'REGISTER',
        expires_at: expiresAt.toISOString(),
        used: false,
      });

    // Send OTP email
    await this.emailService.sendOtpEmail(dto.email, code, 'REGISTER');

    return { message: 'Verification code sent to your email' };
  }

  async verifyOtp(dto: VerifyOtpDto) {
    // Find non-expired, non-used OTP code matching email, code, and purpose
    const { data: otp, error } = await this.getClient()
      .from('otp_codes')
      .select('*')
      .eq('email', dto.email)
      .eq('code', dto.code)
      .eq('purpose', dto.purpose)
      .eq('used', false)
      .gt('expires_at', new Date().toISOString())
      .maybeSingle();

    if (!otp) {
      throw new BadRequestException('Invalid or expired verification code');
    }

    // Mark OTP as used
    await this.getClient()
      .from('otp_codes')
      .update({ used: true })
      .eq('id', otp.id);

    if (dto.purpose === 'REGISTER') {
      // Verify the user
      const { data: user, error: userError } = await this.getClient()
        .from('users')
        .update({ is_verified: true })
        .eq('email', dto.email)
        .select()
        .single();

      if (userError || !user) {
        throw new BadRequestException('User verification failed.');
      }

      // Generate Access & Refresh Tokens
      const tokens = await this.generateTokens(user.id, user.email);

      return {
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        user: {
          id: user.id,
          name: user.name,
          email: user.email,
          targetExam: user.target_exam,
        },
      };
    } else if (dto.purpose === 'RESET_PASSWORD') {
      // Issue a short-lived reset token (JWT, expires 15 mins)
      const resetToken = this.jwtService.sign(
        { email: dto.email, purpose: 'RESET_PASSWORD' },
        {
          secret: process.env.JWT_SECRET || 'fallbackAccessSecret123!',
          expiresIn: '15m',
        },
      );

      return { resetToken };
    }
  }

  async login(dto: LoginDto) {
    // Find user by email
    const { data: user, error } = await this.getClient()
      .from('users')
      .select('*')
      .eq('email', dto.email)
      .maybeSingle();

    if (!user) {
      throw new UnauthorizedException('Invalid credentials');
    }

    if (!user.is_verified) {
      throw new BadRequestException('Please verify your email before logging in');
    }

    // Compare Password
    const passwordMatches = await bcrypt.compare(dto.password, user.password_hash);
    if (!passwordMatches) {
      throw new UnauthorizedException('Invalid credentials');
    }

    // Generate tokens
    const tokens = await this.generateTokens(user.id, user.email);

    return {
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        targetExam: user.target_exam,
      },
    };
  }

  async forgotPassword(dto: ForgotPasswordDto) {
    const { data: user, error } = await this.getClient()
      .from('users')
      .select('id, email, is_verified')
      .eq('email', dto.email)
      .maybeSingle();

    // To prevent email harvesting, we return a success message regardless of existence.
    if (!user || !user.is_verified) {
      return { message: 'Reset code sent to your email' };
    }

    // Invalidate old OTP reset codes
    await this.getClient()
      .from('otp_codes')
      .update({ used: true })
      .eq('email', dto.email)
      .eq('purpose', 'RESET_PASSWORD');

    // Generate code
    const code = this.generate6DigitOtp();
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 mins

    await this.getClient()
      .from('otp_codes')
      .insert({
        email: dto.email,
        code,
        purpose: 'RESET_PASSWORD',
        expires_at: expiresAt.toISOString(),
        used: false,
      });

    // Send code
    await this.emailService.sendOtpEmail(dto.email, code, 'RESET_PASSWORD');

    return { message: 'Reset code sent to your email' };
  }

  async resetPassword(dto: ResetPasswordDto) {
    if (dto.newPassword !== dto.confirmPassword) {
      throw new BadRequestException('Passwords do not match');
    }

    let payload: any;
    try {
      payload = this.jwtService.verify(dto.resetToken, {
        secret: process.env.JWT_SECRET || 'fallbackAccessSecret123!',
      });
    } catch (e) {
      throw new BadRequestException('Invalid or expired reset token');
    }

    if (payload.purpose !== 'RESET_PASSWORD') {
      throw new BadRequestException('Invalid token purpose');
    }

    const { data: user, error: userFindError } = await this.getClient()
      .from('users')
      .select('id, email')
      .eq('email', payload.email)
      .maybeSingle();

    if (!user) {
      throw new BadRequestException('User not found');
    }

    // Hash password (salt 12)
    const newPasswordHash = await bcrypt.hash(dto.newPassword, 12);

    // Update user password
    const { error: updateError } = await this.getClient()
      .from('users')
      .update({ password_hash: newPasswordHash })
      .eq('id', user.id);

    if (updateError) {
      throw new BadRequestException('Failed to update password');
    }

    // Invalidate all OTP codes for this email
    await this.getClient()
      .from('otp_codes')
      .update({ used: true })
      .eq('email', user.email);

    return { message: 'Password updated successfully' };
  }

  async refresh(dto: RefreshDto) {
    try {
      const payload = this.jwtService.verify(dto.refreshToken, {
        secret: process.env.JWT_REFRESH_SECRET || 'fallbackRefreshSecret123!',
      });

      const { data: user, error } = await this.getClient()
        .from('users')
        .select('id, email, is_verified')
        .eq('id', payload.sub)
        .maybeSingle();

      if (error || !user || !user.is_verified) {
        throw new UnauthorizedException('Invalid refresh token');
      }

      // Generate a new token pair
      const tokens = await this.generateTokens(user.id, user.email);
      return tokens;
    } catch (e) {
      throw new UnauthorizedException('Invalid or expired refresh token');
    }
  }

  async resendOtp(dto: ResendOtpDto) {
    // Rate limit: max 3 resends per 15 min per email
    const fifteenMinsAgo = new Date(Date.now() - 15 * 60 * 1000).toISOString();

    const { count, error: countError } = await this.getClient()
      .from('otp_codes')
      .select('*', { count: 'exact', head: true })
      .eq('email', dto.email)
      .eq('purpose', dto.purpose)
      .gt('created_at', fifteenMinsAgo);

    if (countError) {
      throw new BadRequestException('Error validating rate limit.');
    }

    if (count !== null && count >= 3) {
      throw new BadRequestException('Rate limit exceeded. Please wait 15 minutes before requesting another code.');
    }

    // Check if user exists (if registering, we check users table for unverified; if resetting, we check verified)
    const { data: user } = await this.getClient()
      .from('users')
      .select('id, is_verified')
      .eq('email', dto.email)
      .maybeSingle();

    if (dto.purpose === 'RESET_PASSWORD' && (!user || !user.is_verified)) {
      return { message: 'Verification code resent successfully' };
    }

    // Invalidate old OTP codes
    await this.getClient()
      .from('otp_codes')
      .update({ used: true })
      .eq('email', dto.email)
      .eq('purpose', dto.purpose);

    // Generate code
    const code = this.generate6DigitOtp();
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 mins

    await this.getClient()
      .from('otp_codes')
      .insert({
        email: dto.email,
        code,
        purpose: dto.purpose,
        expires_at: expiresAt.toISOString(),
        used: false,
      });

    // Send code
    await this.emailService.sendOtpEmail(dto.email, code, dto.purpose);

    return { message: 'Verification code resent successfully' };
  }

  private async generateTokens(userId: string, email: string) {
    const payload = { sub: userId, email };

    const accessToken = this.jwtService.sign(payload, {
      secret: process.env.JWT_SECRET || 'fallbackAccessSecret123!',
      expiresIn: '1h',
    });

    const refreshToken = this.jwtService.sign(payload, {
      secret: process.env.JWT_REFRESH_SECRET || 'fallbackRefreshSecret123!',
      expiresIn: '7d',
    });

    return {
      accessToken,
      refreshToken,
    };
  }
}
