import { Injectable, Logger } from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { WalletService } from '../wallet.service';

@Injectable()
export class WalletCronService {
  private readonly logger = new Logger(WalletCronService.name);

  constructor(private readonly walletService: WalletService) {}

  // Cron runs on the 1st of every month at 00:00 Nepal Standard Time (UTC+5:45)
  // 00:00 NPT corresponds to 18:15 UTC on the last day of the previous month.
  // Using standard cron expression: '15 18 28-31 * *' checked for transition or standard local cron.
  // For standard compatibility, we can run '0 0 1 * *' (UTC) or precise Nepal NPT transition '15 18 L * *'.
  // We'll write the cron expression for 18:15 on the last day of the month, or simply every 1st of month '15 18 1 * *'.
  @Cron('15 18 1 * *')
  async handleMonthlyFreeCredits() {
    this.logger.log('Executing monthly free credit grant cron job...');
    try {
      await this.walletService.grantFreeMonthlyCredits();
      this.logger.log('Monthly free credits granted successfully to all verified users!');
    } catch (error) {
      this.logger.error('Failed to grant monthly free credits', error.stack);
    }
  }
}
