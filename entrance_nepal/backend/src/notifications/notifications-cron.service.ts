import { Injectable } from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { SupabaseService } from '../database/supabase.service';
import { NotificationsService } from './notifications.service';

@Injectable()
export class NotificationsCronService {
  constructor(
    private readonly supabaseService: SupabaseService,
    private readonly notificationsService: NotificationsService,
  ) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  // 1. Credit expiry warning (daily at 9:00 AM NPT -> 03:15 AM UTC)
  @Cron('0 15 3 * * *')
  async handleCreditExpiryWarnings() {
    const today = new Date();
    const threeDaysLater = new Date(today);
    threeDaysLater.setDate(today.getDate() + 3);
    
    const targetDateStr = threeDaysLater.toISOString().split('T')[0];

    // Find purchase grants expiring precisely on this day
    const { data: grants } = await this.getClient()
      .from('credit_grants')
      .select('user_id, credit_type, quantity')
      .eq('source', 'PURCHASE')
      .filter('expires_at', 'gte', `${targetDateStr}T00:00:00`)
      .filter('expires_at', 'lte', `${targetDateStr}T23:59:59`);

    if (!grants || grants.length === 0) return;

    for (const grant of grants) {
      // Fetch user device token
      const { data: user } = await this.getClient()
        .from('users')
        .select('fcm_token, notification_settings')
        .eq('id', grant.user_id)
        .single();

      if (user?.fcm_token) {
        // Verify user opted in to warnings
        const settings = user.notification_settings as Record<string, boolean> | null;
        if (settings?.credit_expiry !== false) {
          await this.notificationsService.sendPushNotification(
            user.fcm_token,
            '⏰ Credits Expiring Soon!',
            `Your ${grant.quantity} ${grant.credit_type} test credits will expire in 3 days. Use them before they're gone!`,
            { route: '/wallet' },
          );
        }
      }
    }
  }

  // 2. Exam countdown daily reminders (daily at 9:00 AM NPT -> 03:15 AM UTC)
  @Cron('0 15 3 * * *')
  async handleExamCountdownReminders() {
    const today = new Date();
    const sevenDaysLater = new Date(today);
    sevenDaysLater.setDate(today.getDate() + 7);
    
    const targetDateStr = sevenDaysLater.toISOString().split('T')[0];

    // Find users whose scheduled exam date is in exactly 7 days
    const { data: users } = await this.getClient()
      .from('users')
      .select('fcm_token, notification_settings')
      .eq('exam_date', targetDateStr);

    if (!users || users.length === 0) return;

    for (const user of users) {
      if (user.fcm_token) {
        const settings = user.notification_settings as Record<string, boolean> | null;
        if (settings?.exam_countdown !== false) {
          await this.notificationsService.sendPushNotification(
            user.fcm_token,
            '📅 Exam Countdown Alert!',
            'Exactly 7 days left until your entrance exam! Take a full practice mock test today.',
            { route: '/tests' },
          );
        }
      }
    }
  }

  // 3. Helper to broadcast new test set notifications
  async notifyNewTestPublished(testTitle: string, examType: string) {
    const { data: users } = await this.getClient()
      .from('users')
      .select('fcm_token')
      .not('fcm_token', 'is', null);

    if (!users || users.length === 0) return;

    const tokens = users.map((u) => u.fcm_token).filter(Boolean) as string[];
    
    await this.notificationsService.sendMulticastNotification(
      tokens,
      '📝 New Mock Test Published!',
      `A brand new ${examType} mock test is available: "${testTitle}". Log in and practice now!`,
      { route: '/tests' },
    );
  }
}
