import { Module } from '@nestjs/common';
import { ExamController } from './exam.controller';
import { ExamService } from './exam.service';
import { ExamCronService } from './cron/exam-cron.service';
import { WalletModule } from '../wallet/wallet.module';

@Module({
  imports: [WalletModule],
  controllers: [ExamController],
  providers: [ExamService, ExamCronService],
  exports: [ExamService],
})
export class ExamModule {}
