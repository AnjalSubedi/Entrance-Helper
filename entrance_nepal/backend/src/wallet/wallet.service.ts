import { Injectable, BadRequestException, HttpException, HttpStatus } from '@nestjs/common';
import { SupabaseService } from '../database/supabase.service';

@Injectable()
export class WalletService {
  constructor(private readonly supabaseService: SupabaseService) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  async getBalance(userId: string) {
    // Get wallet row
    const { data: wallet, error: walletError } = await this.getClient()
      .from('user_wallet')
      .select('*')
      .eq('user_id', userId)
      .maybeSingle();

    if (!wallet) {
      throw new BadRequestException('Wallet not found for this user');
    }

    // Get active credit grants (not expired, with remaining credits)
    const { data: grants } = await this.getClient()
      .from('credit_grants')
      .select('id, credits, exam_type, expires_at')
      .eq('user_id', userId)
      .gt('credits', 0)
      .gt('expires_at', new Date().toISOString())
      .order('expires_at', { ascending: true });

    return {
      ioeCredits: wallet.ioe_credits,
      kuCredits: wallet.ku_credits,
      comboCredits: wallet.combo_credits,
      grants: grants || [],
    };
  }

  async deductCredit(userId: string, examType: 'IOE' | 'KU') {
    // 1. Get current wallet credits
    const { data: wallet, error: walletError } = await this.getClient()
      .from('user_wallet')
      .select('*')
      .eq('user_id', userId)
      .single();

    if (walletError || !wallet) {
      throw new BadRequestException('Wallet not initialized');
    }

    let targetColumn = '';
    let remainingCredits = 0;

    if (examType === 'IOE') {
      if (wallet.ioe_credits > 0) {
        targetColumn = 'ioe_credits';
        remainingCredits = wallet.ioe_credits - 1;
      } else if (wallet.combo_credits > 0) {
        targetColumn = 'combo_credits';
        remainingCredits = wallet.combo_credits - 1;
      } else {
        throw new HttpException('Insufficient credits to start exam', HttpStatus.PAYMENT_REQUIRED);
      }
    } else if (examType === 'KU') {
      if (wallet.ku_credits > 0) {
        targetColumn = 'ku_credits';
        remainingCredits = wallet.ku_credits - 1;
      } else if (wallet.combo_credits > 0) {
        targetColumn = 'combo_credits';
        remainingCredits = wallet.combo_credits - 1;
      } else {
        throw new HttpException('Insufficient credits to start exam', HttpStatus.PAYMENT_REQUIRED);
      }
    } else {
      throw new BadRequestException('Invalid exam type specified');
    }

    // Deduct 1 from appropriate counter in user_wallet
    const { error: updateError } = await this.getClient()
      .from('user_wallet')
      .update({ [targetColumn]: remainingCredits })
      .eq('id', wallet.id);

    if (updateError) {
      throw new BadRequestException('Failed to process credit deduction');
    }

    // 2. Update credit grants (deduct from soonest-expiring grant first)
    // Find active grants matching this exam type or COMBO
    const examTypesToFind = targetColumn === 'combo_credits' ? ['COMBO'] : [examType, 'COMBO'];

    const { data: grants } = await this.getClient()
      .from('credit_grants')
      .select('*')
      .eq('user_id', userId)
      .in('exam_type', examTypesToFind)
      .gt('credits', 0)
      .gt('expires_at', new Date().toISOString())
      .order('expires_at', { ascending: true });

    if (grants && grants.length > 0) {
      const soonestGrant = grants[0];
      await this.getClient()
        .from('credit_grants')
        .update({ credits: soonestGrant.credits - 1 })
        .eq('id', soonestGrant.id);
    }

    return {
      success: true,
      remainingCredits,
      deductedFrom: targetColumn,
    };
  }

  async getTransactions(userId: string, page = 1, limit = 10) {
    const from = (page - 1) * limit;
    const to = from + limit - 1;

    const { data: transactions, error, count } = await this.getClient()
      .from('transactions')
      .select('*', { count: 'exact' })
      .eq('user_id', userId)
      .order('created_at', { ascending: false })
      .range(from, to);

    if (error) {
      throw new BadRequestException('Failed to fetch transaction logs');
    }

    return {
      transactions: transactions || [],
      total: count || 0,
      page,
      limit,
    };
  }

  async grantFreeMonthlyCredits() {
    // 1. Get all verified users
    const { data: users, error } = await this.getClient()
      .from('users')
      .select('id, email')
      .eq('is_verified', true);

    if (error || !users || users.length === 0) {
      return;
    }

    const expiryDate = new Date();
    // Expires at the end of the current month
    expiryDate.setMonth(expiryDate.getMonth() + 1);
    expiryDate.setDate(0); // Last day of this month
    expiryDate.setHours(23, 59, 59, 999);

    for (const user of users) {
      // Get user wallet
      const { data: wallet } = await this.getClient()
        .from('user_wallet')
        .select('*')
        .eq('user_id', user.id)
        .maybeSingle();

      if (wallet) {
        // Increment wallet counters by 1 for IOE and 1 for KU
        await this.getClient()
          .from('user_wallet')
          .update({
            ioe_credits: wallet.ioe_credits + 1,
            ku_credits: wallet.ku_credits + 1,
          })
          .eq('id', wallet.id);

        // Insert credit grant records
        await this.getClient()
          .from('credit_grants')
          .insert([
            {
              user_id: user.id,
              credits: 1,
              exam_type: 'IOE',
              expires_at: expiryDate.toISOString(),
              source: 'FREE_MONTHLY',
            },
            {
              user_id: user.id,
              credits: 1,
              exam_type: 'KU',
              expires_at: expiryDate.toISOString(),
              source: 'FREE_MONTHLY',
            },
          ]);

        // Placeholder for push notifications:
        // this.notificationService.sendPushNotification(user.id, "Your free monthly tests are ready!");
      }
    }
  }
}
