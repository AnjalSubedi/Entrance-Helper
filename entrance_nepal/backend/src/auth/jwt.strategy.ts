import { Injectable, UnauthorizedException } from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { SupabaseService } from '../database/supabase.service';

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(private readonly supabaseService: SupabaseService) {
    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      ignoreExpiration: false,
      secretOrKey: process.env.JWT_SECRET || 'fallbackAccessSecret123!',
    });
  }

  async validate(payload: any) {
    // Validate that the user exists in Supabase
    const { data: user, error } = await this.supabaseService
      .getClient()
      .from('users')
      .select('id, email, name, is_verified, target_exam')
      .eq('id', payload.sub)
      .single();

    if (error || !user) {
      throw new UnauthorizedException('Invalid token or user not found');
    }

    if (!user.is_verified) {
      throw new UnauthorizedException('Please verify your email before accessing this resource');
    }

    return user;
  }
}
