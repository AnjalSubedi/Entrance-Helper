import { Module } from '@nestjs/common';
import { WalletController } from './wallet.controller';
import { WalletService } from './wallet.service';
import { WalletCronService } from './cron/wallet-cron.service';

@Module({
  controllers: [WalletController],
  providers: [WalletService, WalletCronService],
  exports: [WalletService],
})
export class WalletModule {}
